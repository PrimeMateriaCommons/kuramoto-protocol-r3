module
public import Init
set_option autoImplicit false
set_option maxRecDepth 100000
set_option maxHeartbeats 1000000000
set_option linter.constructorNameAsVariable false
namespace Kuramoto.Kuramoto.Regimes

public inductive PhaseRegime where
  | inPhaseLocked
  | intermediateState
  | outOfPhaseCollapse

public inductive ControlArm where
  | zeroDelayControl
  | decoupledControl
  | delayedKuramotoArm

public structure StationaryOrderBaseline where
  arm : ControlArm
  baselineOrderScaled : Nat

@[expose] public def zeroDelayBaseline : StationaryOrderBaseline := ({ arm := ControlArm.zeroDelayControl, baselineOrderScaled := 995 } : StationaryOrderBaseline)

@[expose] public def decoupledBaseline : StationaryOrderBaseline := ({ arm := ControlArm.decoupledControl, baselineOrderScaled := 637 } : StationaryOrderBaseline)

@[expose] public def classifyOrderParameter (rScaled : Nat) : PhaseRegime := (if (Nat.ble (850) (rScaled)) then PhaseRegime.inPhaseLocked else (if (Nat.ble (rScaled) (150)) then PhaseRegime.outOfPhaseCollapse else PhaseRegime.intermediateState))

public theorem zero_delay_order_is_in_phase : (classifyOrderParameter (995) = PhaseRegime.inPhaseLocked) := by
  rfl

public theorem collapse_threshold_is_out_of_phase : (classifyOrderParameter (150) = PhaseRegime.outOfPhaseCollapse) := by
  rfl

public theorem intermediate_order_is_intermediate : (classifyOrderParameter (500) = PhaseRegime.intermediateState) := by
  rfl

end Kuramoto.Kuramoto.Regimes
