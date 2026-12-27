# Brev cloud GPU: how-to for project threads

Use Brev for anything heavy (rembg / birefnet cut-outs, upscaling, big models, renders).
Martín's PC blue-screens under heavy CPU/RAM load, so heavy jobs do not run on the PC.

## Where it lives
- Brev CLI is installed **inside WSL Ubuntu**, not Windows:
  `wsl -d Ubuntu -- bash -ic "brev ls"`
- Account: Martín's NVIDIA account, org `NCA-ad31-40267`. Credits only, no card connected.
- If `brev ls` says logged out: run `brev login --skip-browser --email <his NVIDIA email>` in WSL
  (in the background), open the printed URL in Chrome where he is signed in to brev.nvidia.com.
- Windows paths inside WSL: `C:\Users\marti\...` is `/mnt/c/Users/marti/...`.

## Rules
1. **Batch.** Collect everything you need and run it in one instance session.
2. **Always delete the instance when done.** `run_rembg_job.sh` does it with a trap, even on error.
   Finish with `brev ls` and make sure nothing is listed. Never leave one running or stopped.
3. **Report after every run:** what the run cost and the credit left
   (top-right badge / Billing page at brev.nvidia.com).
4. Write results to a new folder; never overwrite finished work or delete hi-res originals.

## Cheapest useful GPU
`brev search --sort price` . As of 2026-12-23: `hyperstack_A4000` (16 GB, $0.18/h, ~6.5 min boot)
is the cheapest; `excesssupply_RTX4090` ($0.72/h) for heavier jobs. Boot time is billed too.

## Ready-made job: rembg cut-outs
```
cd /mnt/c/Users/marti/Documents/MartinQuest4Ever_Handoff/tools/brev
bash run_rembg_job.sh <in_dir_with_f_*.png> <out_dir> [MODEL=birefnet-general] [UP=1] [TYPE=hyperstack_A4000]
```
It creates the instance, runs `setup_rembg.sh` (rembg GPU + models), uploads, runs
`MartinQuest4Ever_work/dance/scripts/cutall.py`, downloads to `<out_dir>`, then deletes the instance.

## Other jobs (by hand)
```
brev create mq-job --type hyperstack_A4000
brev exec mq-job @setup.sh            # local script runs remotely
brev copy ./local_dir/ mq-job:/home/ubuntu/job/
brev exec mq-job "cd /home/ubuntu/job && python3 thing.py"
brev copy mq-job:/home/ubuntu/job/out/ ./out/
brev delete mq-job && brev ls
```

## Billing
**Prorated, not whole hours** (tested 2026-12-23). A g4dn.xlarge T4 ($0.63/h) run of about
9 minutes (boot, setup, 56 birefnet cut-outs at 3x, copy back) cost $0.09. A failed run cost $0.13
because the instance sat in "terminating" longer. Charges post to the Billing page
(By Instance tab) about 15 minutes after deletion; the balance badge updates then too.
Boot (~4.5 min) and setup (~2.5 min) are billed, so batch jobs into one session.
Hyperstack ($0.18/h) failed to provision on the first try; g4dn.xlarge (AWS) worked.
The account has no card, only credits ($390.82 left after the test).
