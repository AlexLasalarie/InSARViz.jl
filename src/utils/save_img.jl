"""
    save_img(
        A::Matrix{Float32},
        cmap::Matrix{Float32},
        min_val::Real,
        max_val::Real,
        name::String;
        mask::Bool=false,
        bgd::Symbol=:w
    )

Save a colored image to disk using a custom colormap.

# Positional arguments
- `A`: `Matrix{Float32}` image to plot
- `cmap`: `Matrix{Float32}` colormap
- `min_val`: `Real` lower bound of color bar
- `max_val`: `Real` upper bound of color bar
- `name`: `String` path to output file

# Optional arguments
- `mask`: `Bool` true to set 0-pixels to background color (default is `false`)
- `bgd`: `Symbol` :w for white background (default), :b for black background
"""
function save_img(
    A::Matrix{Float32},
    cmap::Matrix{Float32},
    min_val::Real,
    max_val::Real,
    name::String;
    mask::Bool=false,
    bgd::Symbol=:w
)
    len, wid = size(A)
    img = Matrix{RGB{N0f8}}(undef, len, wid)
    save_img!(img, A, cmap, min_val, max_val, name, mask=mask, bgd=bgd)
end

function save_img!(
    img::Matrix{RGB{N0f8}},
    A::Matrix{Float32},
    cmap::Matrix{Float32},
    min_val::Real,
    max_val::Real,
    name::String;
    mask::Bool=false,
    bgd::Symbol=:w
)
    ncolors = size(cmap, 1)
    rng = Float32(max_val - min_val)
    scale = if iszero(rng)
        zero(Float32)
    else
        Float32((ncolors - 1) / rng)
    end
    for (k, val) in enumerate(A)
        if (mask && iszero(val)) || !isfinite(val)
            if bgd === :w
                img[k] = RGB(1.0, 1.0, 1.0)
            elseif bgd === :b
                img[k] = RGB(0.0, 0.0, 0.0)
            end
        else
            scaled = (val - min_val) * scale + 1
            idx = clamp(round(Int, scaled), 1, ncolors)
            img[k] = RGB(cmap[idx, 1], cmap[idx, 2], cmap[idx, 3])
        end
    end
    save(name, img)
end
