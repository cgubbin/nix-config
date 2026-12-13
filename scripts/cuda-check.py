"""Run a small CUDA correctness check and report a basic matrix benchmark."""

import time

import torch

if not torch.cuda.is_available():
    raise SystemExit("CUDA is unavailable to PyTorch; check driver and toolkit compatibility")

device = torch.device("cuda:0")
print(f"PyTorch: {torch.__version__}; CUDA build: {torch.version.cuda}")
print(f"GPU: {torch.cuda.get_device_name(device)}; capability: {torch.cuda.get_device_capability(device)}")
print(f"Supported architectures: {torch.cuda.get_arch_list()}")

values = torch.tensor([1.0, 2.0, 3.0], device=device)
assert torch.equal((values * 2).cpu(), torch.tensor([2.0, 4.0, 6.0]))
matrix = torch.randn((2048, 2048), device=device)
torch.cuda.synchronize()
start = time.perf_counter()
for _ in range(10):
    result = matrix @ matrix
torch.cuda.synchronize()
elapsed = time.perf_counter() - start
print(f"10 FP32 2048x2048 matrix products: {elapsed:.3f} s")
print(f"Peak allocated GPU memory: {torch.cuda.max_memory_allocated(device) / 2**20:.0f} MiB")
