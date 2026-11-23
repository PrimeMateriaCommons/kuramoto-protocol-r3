module
public import Init
public import LexLeanRuntime.Portable
public import Kuramoto.Kuramoto.Parameters
set_option autoImplicit false
set_option maxRecDepth 100000
set_option maxHeartbeats 1000000000
set_option linter.constructorNameAsVariable false
namespace Kuramoto.Kuramoto.Invariants

@[expose] public def computePi (p : Kuramoto.Kuramoto.Parameters.KuramotoParameters) : Nat := (LexLeanRuntime.quotient ((LexLeanRuntime.multiply ((p).couplingK) ((p).delayTauMs) : Nat)) (1000) (0) : Nat)

@[expose] public def computeThetaTau (p : Kuramoto.Kuramoto.Parameters.KuramotoParameters) : Nat := (LexLeanRuntime.quotient ((LexLeanRuntime.multiply (Kuramoto.Kuramoto.Parameters.meanFrequency (p)) ((p).delayTauMs) : Nat)) (1000) (0) : Nat)

@[expose] public def computeNormalizedDetuning (p : Kuramoto.Kuramoto.Parameters.KuramotoParameters) : Nat := (LexLeanRuntime.quotient ((LexLeanRuntime.multiply (1000) (Kuramoto.Kuramoto.Parameters.frequencyDetuning (p)) : Nat)) ((p).couplingK) (0) : Nat)

public theorem pi_point1_value : (computePi (Kuramoto.Kuramoto.Parameters.defaultPoint1Params) = 100) := by
  rfl

public theorem pi_point2_value : (computePi (Kuramoto.Kuramoto.Parameters.defaultPoint2Params) = 300) := by
  rfl

public theorem pi_point3_value : (computePi (Kuramoto.Kuramoto.Parameters.defaultPoint3Params) = 500) := by
  rfl

public theorem theta_point1_value : (computeThetaTau (Kuramoto.Kuramoto.Parameters.defaultPoint1Params) = 510) := by
  rfl

public theorem theta_point2_value : (computeThetaTau (Kuramoto.Kuramoto.Parameters.defaultPoint2Params) = 1530) := by
  rfl

public theorem detuning_normalized_nominal : (computeNormalizedDetuning (Kuramoto.Kuramoto.Parameters.defaultPoint1Params) = 200) := by
  rfl

public theorem fixed_ratio_theta_over_pi : ((LexLeanRuntime.multiply (10) (computeThetaTau (Kuramoto.Kuramoto.Parameters.defaultPoint1Params)) : Nat) = (LexLeanRuntime.multiply (51) (computePi (Kuramoto.Kuramoto.Parameters.defaultPoint1Params)) : Nat)) := by
  rfl

end Kuramoto.Kuramoto.Invariants
