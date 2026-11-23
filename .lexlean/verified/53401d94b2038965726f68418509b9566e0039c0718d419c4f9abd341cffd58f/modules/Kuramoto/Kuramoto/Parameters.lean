module
public import Init
public import LexLeanRuntime.Portable
set_option autoImplicit false
set_option maxRecDepth 100000
set_option maxHeartbeats 1000000000
set_option linter.constructorNameAsVariable false
namespace Kuramoto.Kuramoto.Parameters

public structure KuramotoParameters where
  omega1 : Nat
  omega2 : Nat
  couplingK : Nat
  delayTauMs : Nat
  noiseSigmaScaled : Nat
  stepDtMs : Nat

@[expose] public def defaultPoint1Params : KuramotoParameters := ({ omega1 := 10000, omega2 := 10400, couplingK := 2000, delayTauMs := 50, noiseSigmaScaled := 50, stepDtMs := 1 } : KuramotoParameters)

@[expose] public def defaultPoint2Params : KuramotoParameters := ({ omega1 := 10000, omega2 := 10400, couplingK := 2000, delayTauMs := 150, noiseSigmaScaled := 50, stepDtMs := 1 } : KuramotoParameters)

@[expose] public def defaultPoint3Params : KuramotoParameters := ({ omega1 := 10000, omega2 := 10400, couplingK := 2000, delayTauMs := 250, noiseSigmaScaled := 50, stepDtMs := 1 } : KuramotoParameters)

@[expose] public def meanFrequency (p : KuramotoParameters) : Nat := (LexLeanRuntime.quotient (((p).omega1 + (p).omega2)) (2) (0) : Nat)

@[expose] public def frequencyDetuning (p : KuramotoParameters) : Nat := (LexLeanRuntime.subtract ((p).omega2) ((p).omega1) : Nat)

@[expose] public def isDelayQuantized (p : KuramotoParameters) : Bool := (Nat.beq ((LexLeanRuntime.remainder ((p).delayTauMs) ((p).stepDtMs) (0) : Nat)) (0))

public theorem parameters_point1_quantized : (isDelayQuantized (defaultPoint1Params) = true) := by
  rfl

public theorem mean_frequency_nominal : (meanFrequency (defaultPoint1Params) = 10200) := by
  rfl

public theorem detuning_nominal : (frequencyDetuning (defaultPoint1Params) = 400) := by
  rfl

end Kuramoto.Kuramoto.Parameters
