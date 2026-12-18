# Linux handoff: KVMem on PolyStrata

This repository is the merged tree: the PolyStrata engine, the KVMem core (`kvmem/`) and the
Python frontend (`terminal/`, `tools/polystrata/`). There are no submodules and no patch stack
to apply — one `git clone` gives you everything.

The step-by-step guide for a fresh Ubuntu 24.04 machine lives in [`handoff/`](../handoff/):

| Start here | What it is |
| --- | --- |
| [`handoff/README.md`](../handoff/README.md) | What the package contains, the one-line conclusion, the directory map |
| [`handoff/docs/04-Agent交接说明.md`](../handoff/docs/04-Agent交接说明.md) | Context for an agent on the new machine: paths, arguments, known traps |
| [`handoff/docs/06-不拷模型与网关适配.md`](../handoff/docs/06-不拷模型与网关适配.md) | Why the models do not need copying, what the gateway changes were |
| [`handoff/scripts/`](../handoff/scripts/) | `00` driver → `01` toolchain → `02` clone → `03` build → `04` launch → `05` verify |

## Layout, as it applies to the commands

The repository root **is** the frontend root. There is no `backends/polystrata/` level.

```
polystrata-kvmem/
├── engine/            CMake project: cmake -S engine -B build-polystrata
├── kvmem/             KVMem core; -DSTRATA_KVMEM_SOURCE_DIR=<repo>/kvmem
├── terminal/          Python frontend (serve/server.py, serve/kvmem.py)
├── tools/polystrata/  adapter entry point (server.py)
├── handoff/           this Linux package
└── build-polystrata/  build output (git-ignored), worker at build-polystrata/strata-poly
```

So `tools/polystrata/server.py --source <repo-root>` and `--worker <repo-root>/build-polystrata/strata-poly`.

## Short version

```bash
export GH_TOKEN=<github token>
git clone --depth 1 https://x-access-token:${GH_TOKEN}@github.com/13223868187/polystrata-kvmem.git ~/polystrata-kvmem
cd ~/polystrata-kvmem/handoff/scripts
chmod +x *.sh
sudo ./00-install-nvidia-driver.sh     # skip if a R580+ driver already works
sudo ./01-install-toolchain.sh         # apt deps + CUDA 13.2 + /opt/kvmem-venv
./02-clone-repo.sh                     # no-op when ~/polystrata-kvmem already exists: only verifies layout
./03-build.sh                          # build-polystrata/strata-poly
./04-launch-server.sh                  # foreground; Ctrl+C to stop
./05-verify.sh                         # in a second terminal
```

Models are not in the repository and do not need to be copied; point `MODELS=` at wherever the
GGUF shards live. See `handoff/docs/05-模型文件清单.md`.
