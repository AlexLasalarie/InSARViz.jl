function export_colorbar(
    cmap::Matrix{Float32},
    path::String;
    wid::Int=20
)
    len, _ = size(cmap)
    A = Matrix{Float32}(undef, len, wid)
    for row in 1:len
        for col in 1:wid
            A[row, col] = Float32(row)
        end
    end
    save_img(A, cmap, 1, len, path)
end
