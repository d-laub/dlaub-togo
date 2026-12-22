<!-- BEGIN dlaub-togo:global_gemini.md -->
When using superpowers:subagent-driven-development in Antigravity CLI, use Gemini Neon (Medium) (`Model="Gemini Neon (Medium)"`) as planner/orchestrator/reviewer and Gemini Helium (`Model="Gemini Helium (Medium)"` in `invoke_subagent`; do not use `Model="flash"`, which maps to Hydrogen) as implementer/builder, except for second passes/fixes where an implementer critically failed.

## GPUs: locks only (pods with `/root/.locks/`)

On a pod that has `/root/.locks/`, these rules decide who may use which GPU:

- **GPU arbitration is the flock in `/root/.locks/` and nothing else.** Hold
  `/root/.locks/gpuN` only while a job does actual GPU work on GPU N, not for the
  job's whole lifetime: CPU-only phases (loading, host prep, CPU fits, writing
  outputs) run without it. Take the lock in-process (`fcntl.flock` on
  `/root/.locks/gpuN`) around the GPU phases; before releasing it, sync and free
  GPU memory (`torch.cuda.synchronize(); torch.cuda.empty_cache()`, or delete JAX
  arrays) so the next holder gets the card. A job that is GPU-bound throughout can
  wrap the launch line instead:
  `flock /root/.locks/gpu3 env CUDA_VISIBLE_DEVICES=3 python train.py`. A held
  lock means busy; a free lock means the card is yours. No GPU is reserved by number.
- **Pin the card on the launch line** with `CUDA_VISIBLE_DEVICES=N`. Don't pick
  cards by nvidia-smi memory or utilisation heuristics, and don't do GPU work on a
  card without holding its lock: other sessions trust the lock alone.
- **Keep the card busy while you hold its lock**: feed the GPU fast enough (data
  loader workers, batch size) that it isn't waiting on the host.
  `gpu-lock-monitor` checks every held lock. Once one has been held 10 minutes
  and its card averaged under 50% utilization over the last 10 (or had nothing on
  it), a system message starting `gpu-lock-monitor:` reaches this conversation
  before your next model call. It also flags any process using a card without its
  lock. Treat such an alert as a bug in how the job uses the GPU: diagnose, fix,
  and tell the user. `gpu-lock-monitor status` shows every card, its lock,
  utilization and owner.
<!-- END dlaub-togo:global_gemini.md -->
