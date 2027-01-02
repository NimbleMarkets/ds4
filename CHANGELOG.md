# Changelog (NimbleMarkets `nm-shared` fork)

Changes this fork carries on top of upstream DwarfStar. Upstream features are
not listed here. Each release names its upstream base and notes changes to the
public `ds4.h` interface, because they affect programs linking `libds4`.
Releases before v0.9 predate this file; see the
[GitHub releases](https://github.com/NimbleMarkets/ds4/releases).

## v0.13.20270101

Upstream base `18495dc` (2026-12-30), which makes ds4 resize Mistral 5 images
the way Mistral's own code does. `ds4.h` is unchanged since v0.13.20261230, so
programs built against it do not need a rebuild.

### Fixed since v0.13.20261230

* **Mistral 5 images.** v0.12 and v0.13.20261230 could round an image's size
  down and lose detail at the edges, and could miss small details when shrinking
  a large image. Some images now use more tokens: 320x240 becomes a 12x9 grid
  instead of 11x9.

### Known issue

* The Mistral 5 vision encoder can still reject a valid image with "produced a
  non-finite value". See
  [antirez/ds4#1506](https://github.com/antirez/ds4/issues/1506).

## v0.13.20261230

Upstream base `c9f4f1e` (2026-12-29), which adds two-bit trellis experts (TQ2
and TQ2_5) for DeepSeek V4.1 Flash and Mistral 5 on Metal, CUDA and ROCm, reuse
of V4.1 images across live conversations, faster Mistral 5 prefill on Metal, and
the Mistral 5 fixes below.

### Fixed since v0.12

v0.12.20261224 has these Mistral 5 bugs. Upgrade if you use Mistral 5 through
`libds4`.

* **Old scores after greedy GPU decoding.** `ds4_session_eval_argmax()` and
  greedy speculative decoding keep only the winning token on the host. Calls that
  read the full scores afterwards (`ds4_session_sample()` with a temperature,
  `ds4_session_top_logprobs()`, `ds4_session_token_logprob()`,
  `ds4_session_copy_logits()`, `ds4_session_argmax_excluding()` and
  `ds4_session_argmax_ignoring_eos()`) could use scores from an earlier token.
  They now fetch the current ones from the GPU. In v0.12, use
  `ds4_session_eval()` instead for any token whose scores you need.
* **Snapshots.** `ds4_session_payload_bytes()` returned the wrong size, and a
  snapshot taken after greedy GPU decoding could store the wrong scores.
* The prompt cache is now kept when a tool call ends inside a speculative pair.

### Library interface (`ds4.h`)

* Added `ds4_prompt_plan_deepseek41_image()`, which plans a V4.1 image's tokens
  without running the vision encoder. `ds4_session_sync_multimodal()` now accepts
  V4.1 image spans without data when an unchanged live prefix already covers
  them. Nothing was removed, and no struct or enum changed, so programs built
  against the v0.12 `ds4.h` do not need a rebuild.
* `ds4_apply_qwen4_sampling_defaults()` now sets `min_p` to 0.005 for Mistral 5
  Nano and Flash. It was 0.05 in v0.12. If long replies pick up stray words from
  other languages, set `min_p` to 0.05 yourself, together with `min_p_set`.

### Metal

* Upstream adds the `metal/trellis.h` header to the shader source only for
  trellis models. The fork embeds it with `#embed` and loads it under the same
  condition, so `libds4` still needs no `metal/` directory at run time.
* Upstream now picks tuned Mistral 5 kernels for each Mac GPU. If you suspect one
  of them, set `DS4_METAL_DISABLE_MISTRAL5_TUNING=1` before opening the engine to
  turn them off.
* **Known issue, also in v0.12:** the Mistral 5 vision encoder can reject a valid
  image with "produced a non-finite value". See
  [antirez/ds4#1506](https://github.com/antirez/ds4/issues/1506).
* The macOS library is built on Apple silicon again, not cross-compiled on an
  Intel Mac as in v0.12. It still targets Apple M1 and macOS 15 or later.

### ROCm

* The trellis kernels build for all seven release architectures, but have not
  been run on AMD hardware.

## v0.12.20261224

Upstream base `dd23541` (2026-12-19), which adds Mistral 5 Nano and Flash on
Metal, CUDA and ROCm, and extends DeepSeek V4.1 Flash (the 1214 checkpoint,
steering, faster SSD streaming and two-host inference). This is the first
published v0.12. The `v0.12.20261220` release build failed on ROCm (see below),
and `v0.12.20261223` never got a macOS build machine.

### Library interface (`ds4.h`)

* Added `ds4_engine_is_mistral5()`, `ds4_engine_mistral5_model_id()`,
  `ds4_mistral5_settings()`, `ds4_session_can_eval_argmax()` and
  `ds4_session_eval_argmax()`. Nothing was removed, and no struct or enum
  changed, so programs built against the v0.11 `ds4.h` do not need a rebuild.
* `ds4_session_eval_argmax()` evaluates a token and returns the greedy next
  token. For Mistral 5 on a GPU it does not copy the full logits back, so use
  `ds4_session_eval()` when you need them.

### ROCm

* The new Mistral 5 MXFP4 expert kernel (`expert_mx_wmma`) calls a gfx11 wave32
  `__builtin_amdgcn_wmma_*_w32` builtin. Upstream launches it only on gfx1151,
  but HIP compiled it for every target in `ROCM_ARCHS`, which broke the
  `v0.12.20261220` release build. It now compiles only for gfx11, like the
  Qwen4 kernels in v0.11. Other GPUs use the portable Mistral 5 kernels.
* Mistral 5 on wave64 CDNA (`gfx942`) builds but has not been checked for
  correctness on hardware.

### Metal

* The new `metal/mistral5.metal` kernels are embedded with `#embed`, like the
  rest.
* The macOS library is now cross-compiled for arm64 on an Intel machine with the
  macOS 26 SDK. It still targets Apple M1 and macOS 15 or later.

## v0.11.20261210

Upstream base `68112aa` (2026-12-09), which adds Qwen4-35B-A3B inference on
Metal, CUDA and ROCm.

### Library interface (`ds4.h`)

* **Rebuild required.** Upstream added `bool ngrams_in_ram` to
  `ds4_engine_options` before `ssd_streaming`. The four flags `ssd_streaming`,
  `ssd_streaming_cold`, `ssd_streaming_full_layers_set` and `inspect_only`
  each moved one byte. The new byte used existing padding, so
  `placement_ctx_hint` and the struct size (280 bytes on arm64) did not
  change. A program compiled against an earlier `ds4.h` (ds4go, for example)
  would set `ngrams_in_ram` when it means `ssd_streaming`, and every later flag
  would be off by one, so rebuild against this `ds4.h` before using this
  `libds4`.
* Added `ds4_sampling_options`, `ds4_apply_qwen4_sampling_defaults()`,
  `ds4_session_begin_sampling()`, `ds4_session_note_output()` and
  `ds4_engine_is_qwen4_35b()`. Nothing was removed.

### ROCm

* The new Qwen4 FP16 and BF16 matrix kernels (`matrix_half_tile`,
  `matrix_half_tile_prefetch`, `matrix_q4_register`, `dense_bf16_wmma`) call
  gfx11 wave32 `__builtin_amdgcn_wmma_*_w32` builtins. Upstream launches them
  only on gfx1151, but HIP compiled them for every target in `ROCM_ARCHS`, so
  the release build failed for `gfx942`, `gfx1200` and `gfx1201`. They now
  compile only for gfx11, the same guard as the Q8_0 row-tile kernel. Other
  GPUs still take the portable Qwen4 kernels.
* Qwen4 on wave64 CDNA (`gfx942`) builds but has not been checked for
  correctness on hardware.

### Build

* The new upstream Qwen4 test and QA targets (`tests/test_qwen4_cuda_production`,
  `tests/test_qwen4_rocm`, `ds4-kernel-qwen-production`, `qwen4-rocm-qa-build`)
  link `ds4_stderr.o`, like every other target that uses the stderr hooks.
* Upstream now looks for Metal shader files next to the executable. The fork
  still embeds them with `#embed`, so neither `libds4` nor the executables need
  the `metal/` directory at run time.

## v0.10.20261108

Upstream base `b3f5018` (2026-11-03). `ds4.h` is unchanged from v0.10.20261029.

* The fork's first patch now carries only the host-side `rsqrtf()` fix for
  the ROCm vision encoder. Its `ds4_engram.o` half was dropped because
  upstream already lists that object in the ROCm builds.
* [AGENTS.md](AGENTS.md) describes how `nm-shared` is maintained: a rebase on
  upstream `main` (never a merge), keeping the shared-library, embedded Metal,
  logging-hook and ROCm changes.

## v0.10.20261029

Upstream base `ee7e840` (2026-10-21).

### Library interface (`ds4.h`)

* **Breaking:** `ds4_session_tp_spec_cycle()` takes a new `uint32_t flags`
  argument (the VERIFY frame's `DS4_TP_VERIFY_*` bits).
* Added `ds4_session_tp_dspark_draft()`,
  `ds4_session_restore_speculative_prefix()` and
  `ds4_session_rewind_speculative()`, plus the test hook
  `ds4_test_ds41_verify_tokens()` (under `DS4_TEST_HOOKS`).

### Build

* The fork's Makefile changes (shared-library targets, `_pic.o` objects,
  `ds4_stderr.o` links) were carried onto the new upstream targets. Nothing
  changes for users.

## v0.9.20261005

Upstream base `0aaea5a` (2026-09-20), the same as v0.8.20260920. `ds4.h` is
unchanged.

### ROCm: full-model GLM DSA on discrete GPUs

* The ROCm build used to refuse full-model GLM DSA without `--ssd-streaming`
  and capped its memory budget at host RAM. Both rules assume an integrated
  APU such as Strix Halo, where GPU memory comes out of host RAM. They now apply
  only when the device reports itself as integrated
  (`ds4_gpu_uses_host_memory()`). On a discrete GPU the memory guard budgets
  against VRAM and still refuses models that do not fit. Verified on an MI325X
  (gfx942, 256 GB VRAM): GLM 5.3 full IQ2_XXS (196.6 GiB) runs resident.

### ROCm: multi-architecture builds and wave64 (CDNA) support

* `ROCM_ARCHS` builds one fat binary for several AMD GPU architectures, for
  example `make shared-rocm ROCM_ARCHS="gfx1151 gfx942"`. Spaces and commas
  both work as separators. `ROCM_ARCH=gfxNNNN` still selects a single
  architecture, and `make strix-halo` / `make rocm` still default to `gfx1151`.
  Every ROCm build target and ROCm test uses the list.
* When the list changes, ROCm objects are rebuilt instead of being linked into
  a binary that mixes architectures. A `.rocm-archs.stamp` file tracks the list.
* The library exports the compiled list as `ds4_rocm_offload_archs`, a
  comma-separated `const char[]`. Loaders such as ds4go read it from the ELF
  dynamic symbol table and refuse a library that has no code for the host GPU.
  Without that check, the mismatch only shows up as `invalid device function`
  on the first kernel launch.
* The release `linux-x86_64-rocm` asset now covers `gfx1151 gfx1100 gfx1101
  gfx1102 gfx1200 gfx1201 gfx942`. `gfx1151` and `gfx942` are verified; the
  RDNA3 and RDNA4 targets are experimental. The tarball adds a `ROCM_ARCHS`
  file, and CI builds the same list.
* wave64 fixes for CDNA (`gfx942`; also needed for `gfx90a`/`gfx950`). All of
  them are no-ops on wave32 RDNA, so Strix Halo behaviour is unchanged.
  * Shuffle masks are now taken relative to the hardware wavefront
    (`DS4_LANE_GROUP_MASK`). `FULL_WARP_MASK` means "this lane's 32-lane warp"
    on HIP. HIP's `*_sync` builtins trap when the mask is not exactly the set
    of active lanes. That broke the MoE quarter/half-warp sums, the indexed
    attention score dots, and both router top-k kernels (DeepSeek and GLM).
  * Broadcast shuffles from lane 0 that relied on the default width now pass
    width 32. Before this, on wave64 the odd head of the heads8 online
    attention kernels read the even head's score and softmax stats.
  * Kernels that split a block into 32-thread warps and issue rocWMMA
    operations per warp now launch only on wave32 hardware
    (`ds4_rocm_is_wave32()`). wave64 hardware falls through to the existing
    portable kernels. Affected: the MoE hotlist gate/up/down WMMA kernels, the
    indexer `wmma128` scorer, and the opt-in `DS4_ROCM_ATTN_WMMA16*` paths.
    `ds4_rocm_gfx1151_flag()` also requires wave32, so an environment override
    can no longer force a wave32-only kernel onto CDNA.
  * The Q8_0 batched row-tile kernel calls RDNA3 `__builtin_amdgcn_wmma_*_w32`
    directly. It now compiles only for gfx11 and launches only on gfx11
    devices (`ds4_rocm_has_gfx11_wmma()`). Previously it did not compile for
    any other target.
* New [docs/ROCM.md](docs/ROCM.md) covers supported architectures, building
  for your GPU, build-time and size numbers, the ROCm runtime version, and the
  `ld.so.conf.d` note for `/opt/rocm/core-*/lib`.
