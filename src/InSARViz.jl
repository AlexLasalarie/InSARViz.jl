module InSARViz

# ----- External dependencies
using Colors            # create RGB objects
using Images            # for saving images
using ImageIO           # PNG encoder
using LinearAlgebra     # matrix manipulation for igram I/O
using Statistics        # for amplitude bounds

# ----- Internal dependencies

# File IO
include("fileio/read_wrp_igram.jl")
include("fileio/read_unw_igram.jl")

# Plotting utilities
include("utils/interp.jl")
include("utils/cmap.jl")
include("utils/save_img.jl")
include("utils/wrap.jl")
include("utils/export_colorbar.jl")

# ------ Exports
export make_list
export plot_wrp_igrams
export plot_unw_igrams
export plot_defs
export plot_cohs
export panels
export export_colorbar

# ----- Functions
"""
    make_list(
        dirpath::String,
        extension::String
    )

Create a list of all the files with a given extension within a directory.

# Positional Arguments
- `dirpath`: `String` path to directory containing the files
- `extension`: `String` file extension to search for

# Returns
`Vector{String}`: list of absolute paths
"""
function make_list(
    dirpath::String,
    extension::String
)
    file_list = readdir(dirpath)
    files = Vector{String}()
    for file_name in file_list
        if endswith(file_name, extension)
            full_path = joinpath(dirpath, file_name)
            push!(files, abspath(full_path))
        end
    end
    return files
end

"""
    plot_wrp_igrams(
    file_paths::Vector{String},
    wid::Int,
    len::Int;
    plot_amp::Bool=false,
    mask::Bool=false,
    background::Symbol=:w,
    min_quantile::Real=0.01,
    max_quantile::Real=0.99
)

Plot the `phase` and `amplitude` (optional) of a list of wrapped interferograms 
as `.png` images.

# Positional Arguments
- `file_paths`: `Vector{String}` listed of wrapped interferograms
- `wid`: `Int` width of the wrapped interferograms (in pixels)
- `len`: `Int` length of the wrapped interferograms (in pixels)

# Optional Arguments
- `plot_amp`: `Bool` set to `true` to plot the amplitude (default is `false`)
- `mask`: `Bool` mask pixels with value of zero if `true` (default is `false`)
- `background`: `Symbol` color of background `:w` for white, `:b` for black
- `min_quantile`: `Real` min amplitude quantile to clip to (default is `0.01`)
- `max_quantile`: `Real` max amplitude quantile to clip to (default is `0.99`)

# Returns
PNG images of the amplitude (optional) and wrapped phase.

# Notes
Output naming convention:
- <name>_amp.png: amplitude of the wrapped interferogram
- <name>_phi.png: phase of the wrapped interferogram
"""
function plot_wrp_igrams(
    file_paths::Vector{String},
    wid::Int,
    len::Int;
    plot_amp::Bool=false,
    mask::Bool=false,
    background::Symbol=:w,
    min_quantile::Real=0.01,
    max_quantile::Real=0.99
)
    # Buffers
    raw = Matrix{ComplexF32}(undef, wid, len)
    int = Matrix{ComplexF32}(undef, len, wid)
    phi = Matrix{Float32}(undef, len, wid)
    img = Matrix{RGB{N0f8}}(undef, len, wid)
    if plot_amp
        amp = Matrix{Float32}(undef, len, wid)
        amp_vec = Vector{Float32}(undef, len * wid)
    end

    # Colormap
    cmap_phi = brew_igram()
    cmap_amp = brew_gray()

    for path in file_paths

        # Read file
        println("Processing: $path")
        read_wrp_igram!(raw, int, path)
        for (k, val) in enumerate(int)
            phi[k] = angle(val)
            if plot_amp
                amp_k = abs(val)
                amp[k] = amp_k
                amp_vec[k] = amp_k
            end
        end

        # Plot to disk
        base_path, _ = splitext(path)
        path_phi = base_path * "_phi.png"
        save_img!(img, phi, cmap_phi, -pi, pi, path_phi, mask=mask, bgd=background)
        if plot_amp
            min_amp, max_amp = quantile!(amp_vec, (min_quantile, max_quantile))
            path_amp = base_path * "_amp.png"
            save_img!(img, amp, cmap_amp, min_amp, max_amp, path_amp, mask=mask, bgd=background)
        end
    end
end

"""
    plot_unw_igrams(
        file_paths::Vector{String},
        wid::Int,
        len::Int;
        plot_amp::Bool=false,
        mask::Bool=false,
        wrap_val::Real=10,
        min_quantile::Real=0.01,
        max_quantile::Real=0.99
    )

Plot the `phase` and `amplitude` (optional) of a list of unwrapped 
interferograms as `.png` images.

# Positional Arguments
- `file_paths`: `Vector{String}` listed of unwrapped interferograms
- `wid`: `Int` width of the unwrapped interferograms (in pixels)
- `len`: `Int` length of the unwrapped interferograms (in pixels)

# Optional Arguments
- `plot_amp`: `Bool` set to `true` to plot the amplitude (default is `false`)
- `mask`: `Bool` mask pixels with value of zero if `true` (default is `false`)
- `wrap_val`: `Real` value to wrap the phase to as `[-val/2.0, val/2.0]`
- `min_quantile`: `Real` min amplitude quantile to clip to (default is `0.01`)
- `max_quantile`: `Real` max amplitude quantile to clip to (default is `0.99`)

# Returns
PNG images of the amplitude (optional) and unwrapped phase.

# Notes
Output naming convention:
- <name>_amp.png: amplitude of the unwrapped interferogram
- <name>_psi.png: phase of the unwrapped interferogram
"""
function plot_unw_igrams(
    file_paths::Vector{String},
    wid::Int,
    len::Int;
    plot_amp::Bool=false,
    mask::Bool=false,
    background::Symbol=:w,
    wrap_val::Real=10,
    min_quantile::Real=0.01,
    max_quantile::Real=0.99
)
    # Buffers
    raw = Matrix{Float32}(undef, 2 * wid, len)
    amp = Matrix{Float32}(undef, len, wid)
    psi = Matrix{Float32}(undef, len, wid)
    amp_vec = Vector{Float32}(undef, len * wid)
    img = Matrix{RGB{N0f8}}(undef, len, wid)

    # Colormaps
    cmap_psi = brew_igram()
    cmap_amp = brew_gray()

    # Process
    for path in file_paths
        # File I/O
        println("Processing: $path")
        read_unw_igram!(raw, amp, psi, path)

        # Wrap the phase to defined value
        wrap!(psi, Float32(-wrap_val / 2.0), Float32(wrap_val / 2.0))

        # Plot to disk
        base_path, _ = splitext(path)
        path_psi = base_path * "_psi.png"
        save_img!(img, psi, cmap_psi, -wrap_val / 2.0, wrap_val / 2.0, path_psi, mask=mask, bgd=background)
        if plot_amp
            for (k, amp_k) in enumerate(amp)
                amp_vec[k] = amp_k
            end
            min_amp, max_amp = quantile!(amp_vec, (min_quantile, max_quantile))
            path_amp = base_path * "_amp.png"
            save_img!(img, amp, cmap_amp, min_amp, max_amp, path_amp, mask=mask, bgd=background)
        end
    end
end

"""
    plot_defs(
        file_paths::Vector{String},
        wid::Int,
        len::Int,
        min_def::Real,
        max_def::Real;
        flip_bar::Bool=false,
        plot_amp::Bool=false,
        mask::Bool=false,
        min_quantile::Real=0.01,
        max_quantile::Real=0.99
    )

Plot the `deformation` and `SAR amplitude` (optional) of a list of deformation 
maps.

# Positional Arguments
- `file_paths`: `Vector{String}` listed of deformation maps
- `wid`: `Int` width of the deformation map (in pixels)
- `len`: `Int` length of the deformation map (in pixels)
- `min_def`: `Real` lower bound of deformation color bar
- `max_def`: `Real` upper bound of deformation color bar

# Optional Arguments
- `flip_bar`: `Bool` set to `true` to show positive phase in red
- `plot_amp`: `Bool` set to `true` to plot the amplitude (default is `false`)
- `mask`: `Bool` mask pixels with value of zero if `true` (default is `false`)
- `min_quantile`: `Real` min amplitude quantile to clip to (default is `0.01`)
- `max_quantile`: `Real` max amplitude quantile to clip to (default is `0.99`)

# Returns
PNG images of the SAR amplitude (optional) and deformation.

# Notes
Output naming convention:
- <name>_amp.png: SAR amplitude map
- <name>_def.png: deformation map
"""
function plot_defs(
    file_paths::Vector{String},
    wid::Int,
    len::Int,
    ranges::Union{
        Tuple{Vararg{Real,2}},
        Tuple{Vararg{Real,4}}
    };
    colormap::Symbol=:byr,
    flip_bar::Bool=false,
    export_bar::Bool=false,
    plot_amp::Bool=false,
    mask::Bool=false,
    background::Symbol=:w,
    min_quantile::Real=0.01,
    max_quantile::Real=0.99
)
    # Buffers
    raw = Matrix{Float32}(undef, 2 * wid, len)
    amp = Matrix{Float32}(undef, len, wid)
    def = Matrix{Float32}(undef, len, wid)
    amp_vec = Vector{Float32}(undef, len * wid)
    img = Matrix{RGB{N0f8}}(undef, len, wid)

    # Colormaps
    if colormap === :byr
        cmap_def = brew_byr(ranges)
    else
        cmap_def = brew_bwr(ranges)
    end
    if flip_bar
        reverse!(cmap_def, dims=1)
    end
    cmap_amp = brew_gray()
    min_def = ranges[1]
    max_def = ranges[end]

    # Process
    for path in file_paths
        # File I/O
        println("Processing: $path")
        read_unw_igram!(raw, amp, def, path)

        # Plot to disk
        base_path, _ = splitext(path)
        path_def = base_path * "_def.png"
        save_img!(img, def, cmap_def, min_def, max_def, path_def, mask=mask, bgd=background)
        if plot_amp
            for (k, amp_k) in enumerate(amp)
                amp_vec[k] = amp_k
            end
            min_amp, max_amp = quantile!(amp_vec, (min_quantile, max_quantile))
            path_amp = base_path * "_amp.png"
            save_img!(img, amp, cmap_amp, min_amp, max_amp, path_amp, mask=mask, bgd=background)
        end
    end

    # Export colorbar
    if export_bar
        path_dir = dirname(file_paths[1])
        path_bar = joinpath(path_dir, "deformation-colorbar.png")
        export_colorbar(cmap_def, path_bar)
    end
end

"""
    plot_cohs(
        file_paths::Vector{String},
        wid::Int,
        len::Int;
        plot_amp::Bool=false,
        mask::Bool=false,
        min_quantile::Real=0.01,
        max_quantile::Real=0.99
    )

Plot the `coherence` and `amplitude` of a list of coherence maps.

# Positional Arguments
- `file_paths`: `Vector{String}` list of coherence maps
- `wid`: `Int` width of the coherence map (in pixels)
- `len`: `Int` length of the coherence map (in pixels)

# Optional Arguments
- `plot_amp`: `Bool` set to `true` to plot the amplitude (default is `false`)
- `mask`: `Bool` mask pixels with value of zero if `true` (default is `false`)
- `min_quantile`: `Real` min amplitude quantile to clip to (default is `0.01`)
- `max_quantile`: `Real` max amplitude quantile to clip to (default is `0.99`)

# Returns
PNG images of the interferogram amplitude (optional) and coherence.

# Notes
Output naming convention:
- <name>_amp.png: amplitude of the interferogram
- <name>_coh.png: coherence of the interferogram
"""
function plot_cohs(
    file_paths::Vector{String},
    wid::Int,
    len::Int;
    plot_amp::Bool=false,
    mask::Bool=false,
    background::Symbol=:w,
    min_quantile::Real=0.01,
    max_quantile::Real=0.99
)
    # Buffers
    raw = Matrix{Float32}(undef, 2 * wid, len)
    coh = Matrix{Float32}(undef, len, wid)
    img = Matrix{RGB{N0f8}}(undef, len, wid)
    amp = Matrix{Float32}(undef, len, wid)
    amp_vec = Vector{Float32}(undef, len * wid)

    # Colormaps
    cmap_coh = brew_coh()
    cmap_amp = brew_gray()

    # Process
    for path in file_paths
        # File I/O
        println("Processing: $path")
        read_unw_igram!(raw, amp, coh, path)

        # Plot to disk
        base_path, _ = splitext(path)
        path_coh = base_path * "_coh.png"
        save_img!(img, coh, cmap_coh, 0.0, 1.0, path_coh, mask=mask, bgd=background)

        # Plot amplitude
        if plot_amp
            for (k, amp_k) in enumerate(amp)
                amp_vec[k] = amp_k
            end
            min_amp, max_amp = quantile!(amp_vec, (min_quantile, max_quantile))
            path_amp = base_path * "_amp.png"
            save_img!(img, amp, cmap_amp, min_amp, max_amp, path_amp, mask=mask, bgd=background)
        end
    end
end

function panels(
    file_paths::Tuple{Vararg{Vector{String}}},
    wid::Int,
    len::Int,
    dirout::String;
    mask::Bool=true,
    background::Symbol=:w,
    wrap_val::Real=10,
    mode::Symbol=:wrp,
    pad::Int=5,
    nrow::Int=1
)
    # Colormap
    cmap = brew_igram()

    # Dimensions
    npanels = length(file_paths)
    ncol = ceil(Int, npanels / nrow)
    len_img = nrow * len + (nrow - 1) * pad
    wid_img = ncol * wid + (ncol - 1) * pad

    if mode === :wrp
        raw = Matrix{ComplexF32}(undef, wid, len)
        int = Matrix{ComplexF32}(undef, len, wid)
        phis = zeros(Float32, len_img, wid_img)
        img = Matrix{RGB{N0f8}}(undef, len_img, wid_img)

        for files in zip(file_paths...)
            for (k, file) in enumerate(files)
                read_wrp_igram!(raw, int, file)
                row_idx = div(k - 1, ncol) + 1
                col_idx = mod1(k, ncol)
                row1 = (row_idx - 1) * (len + pad) + 1
                row2 = row1 + len - 1
                col1 = (col_idx - 1) * (wid + pad) + 1
                col2 = col1 + wid - 1
                for (j, col) in enumerate(col1:col2)
                    for (i, row) in enumerate(row1:row2)
                        phis[row, col] = angle(int[i, j])
                    end
                end
            end
            base_name, _ = splitext(basename(files[1]))
            path_out = joinpath(dirout, base_name * ".png")
            save_img!(img, phis, cmap, -pi, pi, path_out, mask=mask, bgd=background)
            println("Plotted to $path_out")
        end
    elseif mode === :unw
        raw = Matrix{Float32}(undef, 2 * wid, len)
        amp = Matrix{Float32}(undef, len, wid)
        psis = zeros(Float32, len_img, wid_img)
        img = Matrix{RGB{N0f8}}(undef, len_img, wid_img)

        for files in zip(file_paths...)
            for (k, file) in enumerate(files)
                row_idx = div(k - 1, ncol) + 1
                col_idx = mod1(k, ncol)
                row1 = (row_idx - 1) * (len + pad) + 1
                row2 = row1 + len - 1
                col1 = (col_idx - 1) * (wid + pad) + 1
                col2 = col1 + wid - 1
                dest = view(psis, row1:row2, col1:col2)
                read_unw_igram!(raw, amp, dest, file)
            end
            # Wrap the phase to defined value
            wrap!(psis, Float32(-wrap_val / 2.0), Float32(wrap_val / 2.0))

            base_name, _ = splitext(basename(files[1]))
            path_out = joinpath(dirout, base_name * ".png")
            save_img!(img, psis, cmap, -wrap_val / 2.0, wrap_val / 2.0, path_out, mask=mask, bgd=background)
            println("Plotted to $path_out")
        end
    end
end
end
