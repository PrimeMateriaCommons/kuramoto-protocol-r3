module
public import Init
public import LexLeanRuntime.Portable
public import Kuramoto.Kuramoto.Parameters
set_option autoImplicit false
set_option maxRecDepth 100000
set_option maxHeartbeats 1000000000
set_option linter.constructorNameAsVariable false
namespace Kuramoto.Kuramoto.NeuromorphicCoupling

public inductive ComputeMode where
  | TropicalACS
  | PrimeFactorized
  | SpikingLoihi
  | MemristiveCrossbar

public inductive AdmissibilityState where
  | VisibleEmpirical
  | DualShadow
  | RefusalHalt

public structure NeuromorphicOscillator where
  primeIndex : Nat
  computeMode : ComputeMode
  admissibilityState : AdmissibilityState
  synapticEnergyScaledPj : Nat
  tropicalPhase : Nat
  spectralNormBudget : Nat

@[expose] public def isTropicalACS (mode : ComputeMode) : Bool := (match mode with | ComputeMode.TropicalACS => true | ComputeMode.PrimeFactorized => false | ComputeMode.SpikingLoihi => false | ComputeMode.MemristiveCrossbar => false)

@[expose] public def isRefusalHalt (st : AdmissibilityState) : Bool := (match st with | AdmissibilityState.VisibleEmpirical => false | AdmissibilityState.DualShadow => false | AdmissibilityState.RefusalHalt => true)

@[expose] public def admissibleOscillator (osc : NeuromorphicOscillator) : Bool := (match (osc).admissibilityState with | AdmissibilityState.VisibleEmpirical => true | AdmissibilityState.DualShadow => true | AdmissibilityState.RefusalHalt => false)

@[expose] public def tropicalPhaseDistance (left : Nat) (right : Nat) : Nat := (if (Nat.ble (left) (right)) then (LexLeanRuntime.subtract (right) (left) : Nat) else (LexLeanRuntime.subtract (left) (right) : Nat))

@[expose] public def normalizedTropicalDistance (left : Nat) (right : Nat) (budget : Nat) : Nat := (LexLeanRuntime.quotient (tropicalPhaseDistance (left) (right)) (budget) (0) : Nat)

@[expose] public def rescaledNormalizedDistance (left : Nat) (right : Nat) (budget : Nat) (factor : Nat) : Nat := (LexLeanRuntime.quotient (tropicalPhaseDistance ((LexLeanRuntime.multiply (factor) (left) : Nat)) ((LexLeanRuntime.multiply (factor) (right) : Nat))) ((LexLeanRuntime.multiply (factor) (budget) : Nat)) (0) : Nat)

@[expose] public def rescaleOscillator (osc : NeuromorphicOscillator) (factor : Nat) : NeuromorphicOscillator := ({ primeIndex := (osc).primeIndex, computeMode := (osc).computeMode, admissibilityState := (osc).admissibilityState, synapticEnergyScaledPj := (osc).synapticEnergyScaledPj, tropicalPhase := (LexLeanRuntime.multiply (factor) ((osc).tropicalPhase) : Nat), spectralNormBudget := (LexLeanRuntime.multiply (factor) ((osc).spectralNormBudget) : Nat) } : NeuromorphicOscillator)

@[expose] public def couplingWeight (src : NeuromorphicOscillator) (dst : NeuromorphicOscillator) : Nat := (if admissibleOscillator (src) then (if admissibleOscillator (dst) then normalizedTropicalDistance ((src).tropicalPhase) ((dst).tropicalPhase) ((src).spectralNormBudget) else 0) else 0)

@[expose] public def admissibleTickEnergyScaledPj (osc : NeuromorphicOscillator) : Nat := (match (osc).computeMode with | ComputeMode.TropicalACS => 10 | ComputeMode.PrimeFactorized => 8 | ComputeMode.SpikingLoihi => 6 | ComputeMode.MemristiveCrossbar => 4)

@[expose] public def pairTickEnergyScaledPj (leftOsc : NeuromorphicOscillator) (rightOsc : NeuromorphicOscillator) : Nat := (admissibleTickEnergyScaledPj (leftOsc) + admissibleTickEnergyScaledPj (rightOsc))

@[expose] public def nominalAdmissibleOscillator : NeuromorphicOscillator := ({ primeIndex := 2, computeMode := ComputeMode.TropicalACS, admissibilityState := AdmissibilityState.VisibleEmpirical, synapticEnergyScaledPj := 10, tropicalPhase := 7, spectralNormBudget := 2 } : NeuromorphicOscillator)

@[expose] public def nominalAdmissiblePeerOscillator : NeuromorphicOscillator := ({ primeIndex := 5, computeMode := ComputeMode.TropicalACS, admissibilityState := AdmissibilityState.VisibleEmpirical, synapticEnergyScaledPj := 10, tropicalPhase := 3, spectralNormBudget := 2 } : NeuromorphicOscillator)

@[expose] public def nominalRefusalOscillator : NeuromorphicOscillator := ({ primeIndex := 3, computeMode := ComputeMode.TropicalACS, admissibilityState := AdmissibilityState.RefusalHalt, synapticEnergyScaledPj := 10, tropicalPhase := 3, spectralNormBudget := 2 } : NeuromorphicOscillator)

@[expose] public def refusalCollapsesCoupling (src : NeuromorphicOscillator) (dst : NeuromorphicOscillator) : Bool := (isRefusalHalt ((src).admissibilityState) && (Nat.beq (couplingWeight (src) (dst)) (0)))

@[expose] public def tropicalEnergyWithinBound (osc : NeuromorphicOscillator) : Bool := (Nat.ble (admissibleTickEnergyScaledPj (osc)) (10))

@[expose] public def neuromorphicCouplingSound : Bool := (refusalCollapsesCoupling (nominalRefusalOscillator) (nominalAdmissibleOscillator) && tropicalEnergyWithinBound (nominalAdmissibleOscillator))

public theorem refusal_halt_collapses_coupling_to_zero : (couplingWeight (nominalRefusalOscillator) (nominalAdmissibleOscillator) = 0) := by
  rfl

public theorem admissible_coupling_is_positive : ((Nat.blt (0) (couplingWeight (nominalAdmissibleOscillator) (nominalAdmissiblePeerOscillator))) = true) := by
  rfl

public theorem tropical_energy_bound_per_oscillator_tick : (tropicalEnergyWithinBound (nominalAdmissibleOscillator) = true) := by
  rfl

public theorem tropical_energy_bound_per_pair_tick : ((Nat.ble (pairTickEnergyScaledPj (nominalAdmissibleOscillator) (nominalRefusalOscillator)) (20)) = true) := by
  rfl

public theorem tropical_rescaling_invariance : (rescaledNormalizedDistance (7) (3) (2) (5) = normalizedTropicalDistance (7) (3) (2)) := by
  rfl

public theorem refusal_collapse_gate_is_true : (refusalCollapsesCoupling (nominalRefusalOscillator) (nominalAdmissibleOscillator) = true) := by
  rfl

public theorem admissible_gate_is_false : (isRefusalHalt (AdmissibilityState.VisibleEmpirical) = false) := by
  rfl

end Kuramoto.Kuramoto.NeuromorphicCoupling
