# Kitsune compute mode

The compute-awake mode is stopped by default and does not survive a reboot. It requires AC
power when started, locks current sessions, and holds a lid-switch inhibitor.
While the service is active, the Hypridle idle timer does not request suspend.
The Hyprland lid switch binding requests a session lock on lid closure.

```sh
sudo systemctl start kitsune-compute-awake.service
systemctl status kitsune-compute-awake.service
systemd-inhibit --list
sudo systemctl stop kitsune-compute-awake.service
```

Confirm the unit is active: systemd may skip the start when AC power is absent.
If AC power is lost the service exits after its next check, releasing the
inhibitor. If the lid is already closed, releasing the inhibitor does not
guarantee a fresh lid event or immediate suspend. An idle timeout skipped while
the mode is active may need user activity before it is armed again. Stop the
service explicitly before manually suspending and use `systemctl suspend`.
Use the machine with adequate ventilation and observe temperature under load.

Validate in person before relying on unattended access: confirm lock and SSH
from a personal client, close the lid and check connectivity past the idle
timeout, then stop the mode and check normal suspend and resume. Repeat the
lock check after opening and closing the lid. Test loss of AC with a safe
battery level. The configuration's SSH authorization for a personal client
still needs to be supplied and tested. Root storage is encrypted and requires
unlock after a cold boot before the normal SSH and Tailscale services start.

Wake-on-LAN is unverified: the wired interface was disconnected during the
audit, and the wake setting was disabled. Battery charge thresholds were
observed at 60/80 percent. The Raspberry Pi's existing monitoring services
are unchanged.

## CUDA shell

`nix develop path:.#cuda` enters a separate CUDA development environment. It
selects CUDA 13.2, the `sm_120` target and Nixpkgs' prebuilt PyTorch wheel;
the first run may download and package several gigabytes of GPU libraries.
It does not install the toolkit globally or change project lockfiles. Run
`python scripts/cuda-check.py` to check a CUDA calculation and print a small
matrix benchmark. Use `nvidia-smi` or `nvtop` separately for utilization,
VRAM and temperature. The driver must support the selected toolkit; rerun the
check after driver or input upgrades. This shell is independent of a project's
own uv/Pixi environment and does not provide its dependencies.

On the currently running 595.45.04 driver, PyTorch 2.15.0+cu132 detected the
RTX PRO 4000 with compute capability 12.0, passed a simple tensor check, and
ran ten 2048-by-2048 FP32 matrix products in 0.070 seconds with 80 MiB peak
allocated GPU memory. This is a smoke test, not a calibrated benchmark. A
minimal `nvcc -arch=sm_120` kernel also compiled and returned the expected
result. Desktop and suspend behavior with GPU workloads remain untested.

For Rust experiments, `cudarc` offers host-side CUDA driver and runtime
compilation bindings; Rust-CUDA targets kernels written in Rust with a custom
compiler backend. Neither is installed globally or validated here. Start with
an isolated project and test the chosen crate's CUDA 13.2 compatibility before
relying on it.

## On-demand inference

The NixOS configuration installs an NVIDIA-enabled Ollama service
but does not start it at boot. It listens on `127.0.0.1:11434`, does not open
the firewall, disables Ollama cloud features, and stores models on the
encrypted root disk under `/var/lib/ollama/models`. No models are pulled by
activation. After activation, start and stop it deliberately:

```sh
sudo systemctl start ollama.service
systemctl status ollama.service
sudo systemctl stop ollama.service
```

The initial limits are one loaded model, one concurrent request, a queue of
four, five-minute model retention, and a 160 GiB systemd memory cap. The cap
limits service RAM, not GPU VRAM; an over-limit process may be killed. Check
`nvidia-smi` and system memory, particularly for large contexts
and models partly offloaded to RAM. Explicitly approve a model and inspect its
size before pulling it. A configured service and CUDA-capable package do not
establish GPU inference on its own.

An isolated startup check with an empty temporary model directory bound a
test port on loopback, responded to `ollama list`, and reported the RTX PRO
4000 as a CUDA device with compute capability 12.0 and 15.5 GiB total VRAM. This tested the binary
and hardware discovery, not the NixOS service sandbox.

On 2026-12-12, the same temporary server ran `qwen2.5-coder:0.5b` with a
2,048-token context and answered a short Python prompt. Ollama reported the
model as 100% GPU-resident; generation produced 96 tokens at approximately
510 tokens per second. This is a small-model smoke test, not a representative
benchmark of larger models or the NixOS service sandbox. The downloaded model
is in `/tmp/kitsune-ollama-smoke-models`, not the persistent service directory,
and may be removed by temporary-file cleanup.

The activated systemd service was also tested on 2026-12-12. The same model
was pulled into persistent service storage and answered a short Python prompt;
Ollama reported 100% GPU residency and approximately 499 generated tokens per
second for 96 tokens. The service listened on loopback and detected the NVIDIA
GPU under its systemd configuration. After a service restart the model remained
available and another request again ran 100% on the GPU. A subsequent stop
left the service inactive and port 11434 without a listener.

Remote access is deferred. Once personal SSH access has been established, an
SSH local forward can carry the loopback API over Tailscale. Do not bind it to
the LAN or tailnet without a separate access-control review.

## Monitoring

Node Exporter starts with the system and includes battery and systemd metrics.
The NVIDIA exporter is on demand because polling the GPU may interfere with
runtime power management:

```sh
sudo systemctl start prometheus-nvidia-gpu-exporter.service
sudo systemctl stop prometheus-nvidia-gpu-exporter.service
```

The exporters listen on all IPv4 addresses, but their NixOS firewall options do
not open their ports (9100 and 9835). The existing trusted `tailscale0`
interface permits access from the tailnet; this is not restricted to the Pi.
Review tailnet policy and the existing trusted-interface rule when changing
access. On 2026-12-12 both services produced battery and NVIDIA metrics, and
the Pi reached both endpoints over Tailscale. The Pi repository contains a
candidate scrape configuration and excludes these optional jobs from its
generic `up == 0` alert: Kitsune may be asleep and the GPU exporter is normally
stopped. That candidate has been evaluated but not built or deployed, so no Pi
scrape or dashboard has yet been validated. The Pi repository contains other
pending changes; review its full candidate and follow its deployment procedure
before activation. GPU exporter impact on runtime power is still unmeasured.
