module
public import Init
public import Kuramoto.Kuramoto.Hypothesis
public import Kuramoto.Kuramoto.Invariants
public import Kuramoto.Kuramoto.NeuromorphicCoupling
public import Kuramoto.Kuramoto.Parameters
public import Kuramoto.Kuramoto.Regimes
set_option autoImplicit false
set_option maxRecDepth 100000
set_option maxHeartbeats 1000000000
set_option linter.constructorNameAsVariable false
namespace Kuramoto.Main

public theorem kuramoto_integration_sound : ((Kuramoto.Kuramoto.Parameters.isDelayQuantized (Kuramoto.Kuramoto.Parameters.defaultPoint1Params) && ((Nat.beq (Kuramoto.Kuramoto.Invariants.computePi (Kuramoto.Kuramoto.Parameters.defaultPoint1Params)) (100)) && (Nat.beq (Kuramoto.Kuramoto.Invariants.computeThetaTau (Kuramoto.Kuramoto.Parameters.defaultPoint1Params)) (510)))) = true) := by
  rfl

public theorem kuramoto_hypothesis_bracket_coherent : (((Nat.beq (Kuramoto.Kuramoto.Invariants.computePi (Kuramoto.Kuramoto.Parameters.defaultPoint2Params)) (300)) && (Nat.beq (Kuramoto.Kuramoto.Invariants.computePi (Kuramoto.Kuramoto.Parameters.defaultPoint3Params)) (500))) = true) := by
  rfl

public theorem kuramoto_h3_decision_consistency : (Kuramoto.Kuramoto.Hypothesis.evaluatesH3PrimaryCollapse (100) ((Kuramoto.Kuramoto.Regimes.zeroDelayBaseline).baselineOrderScaled) = true) := by
  rfl

public theorem neuromorphic_coupling_integration_sound : (Kuramoto.Kuramoto.NeuromorphicCoupling.neuromorphicCouplingSound = true) := by
  rfl

end Kuramoto.Main
