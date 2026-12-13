{ inputs, ... }:
{
  perSystem =
    { system, ... }:
    let
      cudaPkgs = import inputs.nixpkgs {
        inherit system;
        config = {
          allowUnfree = true;
          cudaSupport = true;
          cudaCapabilities = [ "12.0" ];
        };
        overlays = [
          (_final: prev: { cudaPackages = prev.cudaPackages_13_2; })
        ];
      };
    in
    {
      devShells.cuda = cudaPkgs.mkShell {
        packages = [
          cudaPkgs.cudaPackages.cuda_nvcc
          cudaPkgs.cudaPackages.cuda_cudart
          (cudaPkgs.python3.withPackages (ps: [ ps.torch-bin ]))
        ];
        shellHook = ''
          export LD_LIBRARY_PATH="/run/opengl-driver/lib''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
          export NVCC_PREPEND_FLAGS="-I${cudaPkgs.cudaPackages.cuda_cudart}/include -I${cudaPkgs.cudaPackages.cccl}/include -I${cudaPkgs.cudaPackages.cuda_crt}/include -L${cudaPkgs.cudaPackages.cuda_cudart}/lib"
          echo "CUDA compute shell: run python ${../../scripts/cuda-check.py}"
        '';
      };
    };
}
