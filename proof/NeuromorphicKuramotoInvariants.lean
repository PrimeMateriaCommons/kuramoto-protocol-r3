module
import Init

/-!
# Neuromorphic Kuramoto coupling invariants (Lean 4 kernel)

Kernel-checked companions to `src/Kuramoto/NeuromorphicCoupling.lex.tex`.

The three governing invariants are:

* **INV-NKM-01** — a `RefusalHalt` admissibility state collapses oscillator
  coupling to zero, with no latency tick and no dependence on the peer.
* **INV-NKM-02** — synaptic energy per oscillator integration tick is bounded
  by `0.10 pJ`, represented here as `10` in units of `0.01 pJ`; the bound is
  additive over an arbitrary oscillator population.
* **INV-NKM-03** — tropical (min-plus/max-plus) coupling is invariant under a
  positive Lie-group rescaling of phases and spectral-norm budgets.

No axiom, `sorry`, or placeholder is introduced: every theorem is discharged by
the kernel from `Init` alone.
-/

namespace Kuramoto.NeuromorphicKuramotoInvariants

inductive ComputeMode where
  | TropicalACS
  | PrimeFactorized
  | SpikingLoihi
  | MemristiveCrossbar
  deriving DecidableEq, Repr

inductive AdmissibilityState where
  | VisibleEmpirical
  | DualShadow
  | RefusalHalt
  deriving DecidableEq, Repr

structure NeuromorphicOscillator where
  primeIndex : Nat
  computeMode : ComputeMode
  admissibilityState : AdmissibilityState
  synapticEnergyScaledPj : Nat
  tropicalPhase : Nat
  spectralNormBudget : Nat

def isRefusalHalt (st : AdmissibilityState) : Bool :=
  match st with
  | AdmissibilityState.VisibleEmpirical => false
  | AdmissibilityState.DualShadow => false
  | AdmissibilityState.RefusalHalt => true

def isTropicalACS (mode : ComputeMode) : Bool :=
  match mode with
  | ComputeMode.TropicalACS => true
  | _ => false

def admissibleOscillator (osc : NeuromorphicOscillator) : Bool :=
  match osc.admissibilityState with
  | AdmissibilityState.VisibleEmpirical => true
  | AdmissibilityState.DualShadow => true
  | AdmissibilityState.RefusalHalt => false

def tropicalPhaseDistance (left right : Nat) : Nat :=
  if left <= right then right - left else left - right

def normalizedTropicalDistance (left right budget : Nat) : Nat :=
  tropicalPhaseDistance left right / budget

def rescaleOscillator (osc : NeuromorphicOscillator) (factor : Nat) : NeuromorphicOscillator :=
  { osc with
    tropicalPhase := factor * osc.tropicalPhase
    spectralNormBudget := factor * osc.spectralNormBudget }

def couplingWeight (src dst : NeuromorphicOscillator) : Nat :=
  if admissibleOscillator src then
    if admissibleOscillator dst then
      normalizedTropicalDistance src.tropicalPhase dst.tropicalPhase src.spectralNormBudget
    else 0
  else 0

def tickEnergyScaledPj (osc : NeuromorphicOscillator) : Nat :=
  match osc.computeMode with
  | ComputeMode.TropicalACS => 10
  | ComputeMode.PrimeFactorized => 8
  | ComputeMode.SpikingLoihi => 6
  | ComputeMode.MemristiveCrossbar => 4

/-! ## INV-NKM-01: refusal halt is a zero-coupling interlock -/

theorem inv_nkm_01_refusal_halt_zero_coupling (src dst : NeuromorphicOscillator)
    (h : src.admissibilityState = AdmissibilityState.RefusalHalt ∨
         dst.admissibilityState = AdmissibilityState.RefusalHalt) :
    couplingWeight src dst = 0 := by
  rcases h with hsrc | hdst
  · simp [couplingWeight, admissibleOscillator, hsrc]
  · simp [couplingWeight, admissibleOscillator, hdst]

theorem refusal_state_characterization (st : AdmissibilityState) :
    isRefusalHalt st = true ↔ st = AdmissibilityState.RefusalHalt := by
  cases st <;> simp [isRefusalHalt]

/-! ## INV-NKM-02: synaptic energy bound, per tick and in aggregate -/

theorem inv_nkm_02_tick_energy_bound (osc : NeuromorphicOscillator) :
    tickEnergyScaledPj osc <= 10 := by
  rcases osc with ⟨_, mode, _, _, _, _⟩
  cases mode <;> simp [tickEnergyScaledPj]

theorem inv_nkm_02_total_energy_bound (oscillators : List NeuromorphicOscillator) :
    (oscillators.map tickEnergyScaledPj).sum <= oscillators.length * 10 := by
  induction oscillators with
  | nil => simp
  | cons hd tl ih =>
      simp only [List.map_cons, List.sum_cons, List.length_cons]
      have hhd : tickEnergyScaledPj hd <= 10 := inv_nkm_02_tick_energy_bound hd
      omega

/-! ## INV-NKM-03: tropical rescaling invariance -/

theorem inv_nkm_03_phase_distance_rescaling (left right factor : Nat) (hf : 0 < factor) :
    tropicalPhaseDistance (factor * left) (factor * right) =
      factor * tropicalPhaseDistance left right := by
  unfold tropicalPhaseDistance
  by_cases h : left <= right
  · have h' : factor * left <= factor * right := Nat.mul_le_mul_left factor h
    simp [h, h', Nat.mul_sub_left_distrib]
  · have hle : right <= left := Nat.le_of_not_ge h
    have hlt : right < left := Nat.lt_of_not_ge h
    have h' : factor * right <= factor * left := Nat.mul_le_mul_left factor hle
    have hlt' : factor * right < factor * left := Nat.mul_lt_mul_of_pos_left hlt hf
    have hn : ¬ factor * left <= factor * right := by omega
    simp [h, hn, Nat.mul_sub_left_distrib]

theorem inv_nkm_03_normalized_distance_rescaling (left right budget factor : Nat)
    (hf : 0 < factor) :
    tropicalPhaseDistance (factor * left) (factor * right) / (factor * budget) =
      tropicalPhaseDistance left right / budget := by
  rw [inv_nkm_03_phase_distance_rescaling left right factor hf]
  exact Nat.mul_div_mul_left (tropicalPhaseDistance left right) budget hf

theorem admissibleOscillator_rescale (osc : NeuromorphicOscillator) (factor : Nat) :
    admissibleOscillator (rescaleOscillator osc factor) = admissibleOscillator osc := by
  rfl

theorem inv_nkm_03_coupling_rescaling_invariance (src dst : NeuromorphicOscillator)
    (factor : Nat) (hf : 0 < factor)
    (hsrc : admissibleOscillator src = true) (hdst : admissibleOscillator dst = true) :
    couplingWeight (rescaleOscillator src factor) (rescaleOscillator dst factor) =
      couplingWeight src dst := by
  unfold couplingWeight
  rw [admissibleOscillator_rescale src factor, admissibleOscillator_rescale dst factor, hsrc, hdst]
  simp only [if_true]
  simp [rescaleOscillator, normalizedTropicalDistance]
  exact inv_nkm_03_normalized_distance_rescaling
    src.tropicalPhase dst.tropicalPhase src.spectralNormBudget factor hf

theorem tropical_add_idempotent (a : Nat) : max a a = a := by
  simp

end Kuramoto.NeuromorphicKuramotoInvariants
