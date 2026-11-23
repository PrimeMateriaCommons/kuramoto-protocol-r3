"""
kuramoto_ensemble.py - High-Oscillator and Multi-Delay Kuramoto Integration Engine
Formal Specification & Verification: Einstein (R3 Formalization) / Prime Formal Methods
Adheres to ADR-0024, ADR-0025, and ADR-0026.

Governing Equations:
    For an ensemble of N phase oscillators with arbitrary coupling adjacency A and delay matrix tau:
        d theta_i(t) / dt = omega_i + (K / N) * sum_{j=1}^N A_{ij} * sin(theta_j(t - tau_{ij}) - theta_i(t)) + xi_i(t)
    where:
        <xi_i(t) xi_j(t')> = sigma^2 * delta_{ij} * delta(t - t')

Dimensionless Scaling Invariants (INV-026a):
    Under uniform transformation with scaling factor alpha > 0:
        (K, omega_i) -> (alpha * K, alpha * omega_i)
        tau_{ij}     -> tau_{ij} / alpha
        sigma        -> sqrt(alpha) * sigma
        t            -> alpha * t
    all dimensionless numbers (Pi_ij = K * tau_{ij}, Theta_{ij} = omega_bar * tau_{ij}, etc.)
    and order parameter trajectory R(t') are strictly invariant.

Numerical Scheme:
    Vectorized second-order predictor-corrector (Heun delay differential equation solver)
    with circular history buffer ring.
"""

from dataclasses import dataclass, field
import numpy as np
from typing import Optional, Tuple, Dict, Any, List


@dataclass
class KuramotoEnsembleParameters:
    omega: np.ndarray             # Intrinsic frequencies (rad/s), shape (N,)
    K: float                      # Global coupling capacity (rad/s)
    tau_matrix: np.ndarray        # Pairwise transmission delays (seconds), shape (N, N)
    adjacency: Optional[np.ndarray] = None  # Coupling adjacency matrix (N, N)
    noise_sigma: float = 0.0      # Stochastic phase noise standard deviation (rad/s^{1/2})
    dt: float = 0.001             # Timestep (seconds)

    def __post_init__(self):
        self.omega = np.asarray(self.omega, dtype=np.float64)
        if self.omega.ndim != 1:
            raise ValueError(f"omega must be 1-dimensional, got shape {self.omega.shape}")
        self.N = len(self.omega)
        if self.N < 2:
            raise ValueError(f"Oscillator count N must be >= 2, got {self.N}")

        self.tau_matrix = np.asarray(self.tau_matrix, dtype=np.float64)
        if self.tau_matrix.shape != (self.N, self.N):
            raise ValueError(f"tau_matrix shape must be ({self.N}, {self.N}), got {self.tau_matrix.shape}")
        if np.any(self.tau_matrix < 0.0):
            raise ValueError("All transmission delays in tau_matrix must be non-negative")

        if self.adjacency is None:
            # Default all-to-all without self-coupling
            self.adjacency = np.ones((self.N, self.N), dtype=np.float64) - np.eye(self.N, dtype=np.float64)
        else:
            self.adjacency = np.asarray(self.adjacency, dtype=np.float64)
            if self.adjacency.shape != (self.N, self.N):
                raise ValueError(f"adjacency shape must be ({self.N}, {self.N}), got {self.adjacency.shape}")

        if self.K < 0.0:
            raise ValueError(f"Coupling capacity K must be non-negative, got {self.K}")
        if self.dt <= 0.0:
            raise ValueError(f"Timestep dt must be strictly positive, got {self.dt}")

    @property
    def mean_omega(self) -> float:
        return float(np.mean(self.omega))

    @property
    def mean_tau(self) -> float:
        # Mean off-diagonal delay
        mask = ~np.eye(self.N, dtype=bool)
        if np.any(mask):
            return float(np.mean(self.tau_matrix[mask]))
        return 0.0

    @property
    def pi_eff(self) -> float:
        return self.K * self.mean_tau

    @property
    def theta_tau_eff(self) -> float:
        return self.mean_omega * self.mean_tau

    def is_uniform_delay(self) -> Tuple[bool, float]:
        """Check if all off-diagonal delays are identical."""
        mask = ~np.eye(self.N, dtype=bool)
        off_diag = self.tau_matrix[mask]
        if len(off_diag) == 0:
            return True, 0.0
        val = off_diag[0]
        if np.allclose(off_diag, val, atol=1e-12):
            return True, float(val)
        return False, float(np.mean(off_diag))

    def rescale(self, alpha: float) -> "KuramotoEnsembleParameters":
        """Generate parameter set under uniform dimensionless scaling transformation."""
        if alpha <= 0.0:
            raise ValueError(f"Scale factor alpha must be strictly positive, got {alpha}")
        return KuramotoEnsembleParameters(
            omega=self.omega * alpha,
            K=self.K * alpha,
            tau_matrix=self.tau_matrix / alpha,
            adjacency=self.adjacency.copy(),
            noise_sigma=self.noise_sigma * np.sqrt(alpha),
            dt=self.dt / alpha
        )


class KuramotoEnsembleIntegrator:
    """
    Vectorized second-order predictor-corrector delay differential equation integrator
    for N-oscillator Kuramoto networks with heterogeneous multi-delays.
    """

    def __init__(self, params: KuramotoEnsembleParameters, seed: Optional[int] = None):
        self.params = params
        self.p = params
        self.N = params.N
        self.rng = np.random.default_rng(seed)

        # Quantize delays into integer timesteps
        self.delay_steps_matrix = np.round(self.p.tau_matrix / self.p.dt).astype(np.int64)
        self.max_delay_steps = int(np.max(self.delay_steps_matrix))
        self.buffer_len = max(self.max_delay_steps + 2, 4)

        # Check for uniform delay fast-path
        self.uniform_delay, self.uniform_tau_val = self.p.is_uniform_delay()
        self.uniform_delay_steps = int(np.round(self.uniform_tau_val / self.p.dt))

        # Circular history ring: shape (buffer_len, N)
        self.history = np.zeros((self.buffer_len, self.N), dtype=np.float64)

        # Precompute coupling matrix normalized by N: (K / N) * A
        self.scaled_adj = (self.p.K / self.N) * self.p.adjacency

        # Indices cache for multi-delay
        self.row_indices = np.arange(self.N)[:, None]

    def reset(self, initial_phases: Optional[np.ndarray] = None, seed: Optional[int] = None):
        """Reset integrator state with initial phase values."""
        if seed is not None:
            self.rng = np.random.default_rng(seed)
        if initial_phases is None:
            # Deterministic spread on [-pi, pi)
            initial_phases = np.linspace(-np.pi, np.pi, self.N, endpoint=False)
        else:
            initial_phases = np.asarray(initial_phases, dtype=np.float64)
            if initial_phases.shape != (self.N,):
                raise ValueError(f"initial_phases must have shape ({self.N},), got {initial_phases.shape}")

        # Fill history buffer with stationary initial phases
        self.history[:] = initial_phases[None, :]

    def step(self, t_step: int) -> np.ndarray:
        """
        Advance state by one timestep dt using 2nd-order predictor-corrector (Heun DDE).
        """
        curr_idx = t_step % self.buffer_len
        next_idx = (t_step + 1) % self.buffer_len
        theta = self.history[curr_idx]
        dt = self.p.dt

        # Stochastic noise increment
        if self.p.noise_sigma > 0.0:
            noise = np.sqrt(dt) * self.p.noise_sigma * self.rng.standard_normal(self.N)
        else:
            noise = np.zeros(self.N, dtype=np.float64)

        # --- PREDICTOR STAGE (Euler step at t) ---
        if self.uniform_delay:
            # Fast path: O(N) lookup
            if self.uniform_delay_steps == 0:
                th_del = theta
            else:
                del_idx = (t_step - self.uniform_delay_steps) % self.buffer_len
                th_del = self.history[del_idx]
            # Phase differences: shape (N, N) where entry (i, j) is th_del[j] - theta[i]
            phase_diff = th_del[None, :] - theta[:, None]
        else:
            # General heterogeneous multi-delay path
            del_indices = (t_step - self.delay_steps_matrix) % self.buffer_len
            # Gather delayed state: history[del_indices[i, j], j]
            col_indices = np.arange(self.N)[None, :]
            th_del_mat = self.history[del_indices, col_indices]
            phase_diff = th_del_mat - theta[:, None]

        f_pred = self.p.omega + np.sum(self.scaled_adj * np.sin(phase_diff), axis=1)
        theta_star = theta + dt * f_pred + noise

        # --- CORRECTOR STAGE (Trapezoidal step at t + dt) ---
        if self.uniform_delay:
            if self.uniform_delay_steps == 0:
                th_del_corr = theta_star
            elif self.uniform_delay_steps == 1:
                th_del_corr = theta
            else:
                del_next_idx = (t_step + 1 - self.uniform_delay_steps) % self.buffer_len
                th_del_corr = self.history[del_next_idx]
            phase_diff_corr = th_del_corr[None, :] - theta_star[:, None]
        else:
            # Next delay indices at t + dt
            next_del_indices = (t_step + 1 - self.delay_steps_matrix) % self.buffer_len
            col_indices = np.arange(self.N)[None, :]
            th_del_mat_corr = self.history[next_del_indices, col_indices]
            # Replace tau_ij == 0 with theta_star
            zero_del_mask = (self.delay_steps_matrix == 0)
            if np.any(zero_del_mask):
                th_del_mat_corr[zero_del_mask] = theta_star[col_indices.repeat(self.N, axis=0)[zero_del_mask]]
            phase_diff_corr = th_del_mat_corr - theta_star[:, None]

        f_corr = self.p.omega + np.sum(self.scaled_adj * np.sin(phase_diff_corr), axis=1)
        theta_next = theta + 0.5 * dt * (f_pred + f_corr) + noise

        self.history[next_idx] = theta_next
        return theta_next

    def run(self, num_steps: int, initial_phases: Optional[np.ndarray] = None, seed: Optional[int] = None) -> Dict[str, np.ndarray]:
        """
        Integrate over num_steps, recording time, order parameter R(t), and final state.
        """
        self.reset(initial_phases=initial_phases, seed=seed)
        times = np.arange(num_steps + 1, dtype=np.float64) * self.p.dt
        R_arr = np.empty(num_steps + 1, dtype=np.float64)

        # Initial order parameter
        th0 = self.history[0]
        R_arr[0] = np.abs(np.mean(np.exp(1j * th0)))

        for step_idx in range(num_steps):
            th_next = self.step(step_idx)
            R_arr[step_idx + 1] = np.abs(np.mean(np.exp(1j * th_next)))

        return {
            "times": times,
            "order_parameter": R_arr,
            "final_phases": self.history[(num_steps) % self.buffer_len].copy()
        }
