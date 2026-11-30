# Collection of color maps for different quantities

# ----- Wrapped phase (rainbow)
function brew_igram()
    vec = ones(Float32, 255)
    vec[85:85+85] .= 1 .- 0.6 / 85 .* (0:85)
    vec[85+85:end] .= 0.4 .+ 0.6 / 85 .* (0:85)
    circshift(v::AbstractVector, n::Int) = v[mod.(collect(1:length(v)) .- 1 .- n, length(v)).+1]
    g = circshift(vec, 1)
    b = circshift(g, 85)
    r = circshift(b, 85)
    cmap = hcat(g, b, r)
    return cmap
end

# ------ Coherence (inferno)
function brew_coh()
    # Inferno anchor colors (RGB, normalized to [0, 1])
    anchors = Float32[
        0.0015 0.0005 0.0139
        0.0874 0.0446 0.2248
        0.2582 0.0386 0.4065
        0.4163 0.0902 0.4329
        0.5783 0.1480 0.4044
        0.7357 0.2159 0.3302
        0.8650 0.3168 0.2261
        0.9610 0.4887 0.0843
        0.9876 0.7356 0.1938
        0.9884 0.9984 0.6449
    ]
    cmap = hcat(
        interp(anchors[:, 1], 255),
        interp(anchors[:, 2], 255),
        interp(anchors[:, 3], 255)
    )
    return cmap
end

# ----- Deformation (blue, yellow, red)
function brew_byr()
    anchors = Float32[165 0 38;
        215 48 39;
        244 109 67;
        253 174 97;
        254 224 144;
        255 255 191;
        224 243 248;
        171 217 233;
        116 173 209;
        69 117 180;
        49 54 149] ./ Float32(255.0)
    cmap = hcat(
        interp(anchors[:, 1], 255),
        interp(anchors[:, 2], 255),
        interp(anchors[:, 3], 255)
    )
    return cmap
end

# ----- Amplitude (gray)
function brew_gray()
    vals = range(0.0f0, 1.0f0, length=256)
    return hcat(vals, vals, vals)
end
