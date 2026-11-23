module
public import Init
public import LexLeanRuntime.Portable
set_option autoImplicit false
set_option maxRecDepth 100000
set_option maxHeartbeats 1000000000
set_option linter.constructorNameAsVariable false
namespace Kuramoto.Kuramoto.Hypothesis

public structure H3Specification where
  maxGridStepPi : Nat
  collapseOrderThreshold : Nat
  deltaRMinFactor : Nat
  mdeThresholdScaled : Nat

@[expose] public def nominalH3Specification : H3Specification := ({ maxGridStepPi := 200, collapseOrderThreshold := 150, deltaRMinFactor := 800, mdeThresholdScaled := 796 } : H3Specification)

@[expose] public def isGridStepCompliant (piCurrent : Nat) (piNext : Nat) (maxStep : Nat) : Bool := (Nat.ble ((LexLeanRuntime.subtract (piNext) (piCurrent) : Nat)) (maxStep))

@[expose] public def evaluatesH3PrimaryCollapse (rArmH3 : Nat) (rArmZeroDelay : Nat) : Bool := ((Nat.ble (rArmH3) (150)) && (Nat.ble ((LexLeanRuntime.multiply (800) (rArmZeroDelay) : Nat)) ((LexLeanRuntime.multiply (1000) ((LexLeanRuntime.subtract (rArmZeroDelay) (rArmH3) : Nat)) : Nat))))

@[expose] public def evaluatesMdeGate (sigmaDeltaScaled : Nat) : Bool := (Nat.blt ((LexLeanRuntime.multiply (813) (sigmaDeltaScaled) : Nat)) (796000))

@[expose] public def evaluatesPairedResolvability (meanDeltaRScaled : Nat) (sigmaDeltaScaled : Nat) : Bool := (Nat.blt ((LexLeanRuntime.multiply (3) (sigmaDeltaScaled) : Nat)) (meanDeltaRScaled))

public theorem grid_step_1_to_2_compliant : (isGridStepCompliant (100) (300) (200) = true) := by
  rfl

public theorem grid_step_2_to_3_compliant : (isGridStepCompliant (300) (500) (200) = true) := by
  rfl

public theorem grid_step_3_to_4_compliant : (isGridStepCompliant (500) (700) (200) = true) := by
  rfl

public theorem grid_step_4_to_5_compliant : (isGridStepCompliant (700) (900) (200) = true) := by
  rfl

public theorem grid_step_5_to_6_compliant : (isGridStepCompliant (900) (1100) (200) = true) := by
  rfl

public theorem grid_step_6_to_7_compliant : (isGridStepCompliant (1100) (1300) (200) = true) := by
  rfl

public theorem grid_step_7_to_8_compliant : (isGridStepCompliant (1300) (1500) (200) = true) := by
  rfl

public theorem h3_collapse_valid_at_arm : (evaluatesH3PrimaryCollapse (100) (995) = true) := by
  rfl

public theorem h3_no_collapse_at_locked : (evaluatesH3PrimaryCollapse (900) (995) = false) := by
  rfl

public theorem mde_gate_passes_for_pilot_variance : (evaluatesMdeGate (50) = true) := by
  rfl

public theorem paired_resolvability_passes_for_observed_delta : (evaluatesPairedResolvability (850) (50) = true) := by
  rfl

public theorem critical_delay_bracket_ordered : ((Nat.blt (300) (500)) = true) := by
  rfl

end Kuramoto.Kuramoto.Hypothesis
