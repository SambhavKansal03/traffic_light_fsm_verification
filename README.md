# Traffic Light FSM — Self-Checking Testbench (Icarus Verilog)

A self-checking testbench for a 2-way intersection traffic light controller,
written as a Moore finite state machine. Runs on **Icarus Verilog** with no
other tools required — same style as the FIFO verification project, applied
to a different kind of correctness: legal state sequencing instead of data
correctness.

## What this project demonstrates

- **DUT**: A Moore FSM cycling through 4 phases —
  `NS_GREEN -> NS_YELLOW -> EW_GREEN -> EW_YELLOW -> (repeat)` —
  controlling traffic lights for North-South and East-West traffic
- **Self-checking testbench**: continuously decodes the DUT's light outputs
  back into a phase, and checks that phase transitions only ever happen in
  the legal round-robin order (no skipped or reversed states)
- **Assertions**:
  - One-hot checks — exactly one light (red/yellow/green) is ever on per
    direction
  - **Safety assertion** — the two directions can never both show green at
    the same time
  - Legality check — every observed transition matches the FSM's defined
    legal order
- **Manual coverage**: tracks whether every state was visited and every
  legal transition was actually exercised during the run

## Repo structure

```
traffic_light_fsm_project/
├── rtl/
│   └── traffic_light_fsm.sv   # DUT: 2-way intersection FSM
├── tb/
│   └── traffic_light_tb.sv    # Self-checking testbench (single file)
├── Makefile
└── README.md
```

## How to run it

Requires Icarus Verilog:

```bash
sudo apt-get install iverilog gtkwave    # gtkwave optional, for waveforms
```

Then from the project root:

```bash
make run
```

This compiles `rtl/traffic_light_fsm.sv` and `tb/traffic_light_tb.sv` with
`iverilog -g2012` and runs the simulation with `vvp`. Since this FSM is
free-running (no external stimulus to drive — it just cycles on its own),
the testbench simply resets it and observes it for several hundred clock
cycles, checking every single cycle along the way.

Expected output shape:

```
[35] RESET complete
[35] --- Running FSM freely for 400 cycles ---
=====================================================
 TEST SUMMARY
   Legal transitions observed : 18
   Failures (illegal/unsafe)  : 0
-----------------------------------------------------
 COVERAGE (manual bins)
   NS_GREEN visited   : HIT
   NS_YELLOW visited  : HIT
   EW_GREEN visited   : HIT
   EW_YELLOW visited  : HIT
   Transition NS_G->NS_Y : HIT
   Transition NS_Y->EW_G : HIT
   Transition EW_G->EW_Y : HIT
   Transition EW_Y->NS_G : HIT
=====================================================
 RESULT: ALL CHECKS PASSED
```

*(Replace this block with your actual console output once you run it — exact
numbers depend on `NUM_CYCLES_TO_RUN` and the timing parameters.)*

To view waveforms: `make wave`
To clean build artifacts: `make clean`

## What the assertions catch

| Check | What it verifies |
|---|---|
| One-hot per direction | Exactly one light is ever active per direction — never two, never zero |
| Safety (no double green) | The two directions are never both green at once — the one thing this design must never do |
| Legal transition order | The FSM only ever advances through its 4 phases in the defined round-robin order |

## Possible extensions

- Add a pedestrian-crossing request input and an extra phase for it
- Make green/yellow durations run-time configurable instead of fixed parameters
- Add a fault-injection test (temporarily force an illegal state) to confirm
  the checker actually catches it — useful to demonstrate in an interview
  that the checks are real and not just always passing by construction
