import Mathlib

/-!
# Bosonic Gaussian Mode Entropy

Shared real-analytic helper `bosonicEntropy` for Track 2 (`GaussianCV`, `GaussianMaxEnt`,
`LatticeAreaLaw`), modeling the von Neumann entropy
`g(n̄) = (n̄ + 1) log(n̄ + 1) - n̄ log n̄ = (x + 1/2) log(x + 1/2) - (x - 1/2) log(x - 1/2)`
of a single bosonic mode with symplectic eigenvalue `x = ν / ħ = n̄ + 1/2 ≥ 1/2`.
-/

namespace DotProduct.QuantumInfo

/-- Bosonic mode entropy `g(x) = (x + 1/2) log(x + 1/2) - (x - 1/2) log(x - 1/2)` for
symplectic ratio `x = ν / ħ ≥ 1/2` (vanishing at the pure vacuum value `x = 1/2`). -/
noncomputable def bosonicEntropy (x : ℝ) : ℝ :=
  (x + 1 / 2) * Real.log (x + 1 / 2) - (x - 1 / 2) * Real.log (x - 1 / 2)

@[simp]
theorem bosonicEntropy_half : bosonicEntropy (1 / 2) = 0 := by
  unfold bosonicEntropy
  norm_num

theorem bosonicEntropy_eq_occupation {nbar : ℝ} :
    bosonicEntropy (nbar + 1 / 2) =
      (nbar + 1) * Real.log (nbar + 1) - nbar * Real.log nbar := by
  unfold bosonicEntropy
  ring_nf

theorem bosonicEntropy_eq_log_add {ε : ℝ} (hε : 0 < ε) :
    bosonicEntropy (1 / 2 + ε) = Real.log (1 + ε) + ε * Real.log (1 + 1 / ε) := by
  unfold bosonicEntropy
  have h1 : (1 / 2 + ε) + 1 / 2 = 1 + ε := by ring
  have h2 : (1 / 2 + ε) - 1 / 2 = ε := by ring
  rw [h1, h2]
  have h1ε : 0 < 1 + ε := by linarith
  have hdiv : (1 + ε) / ε = 1 + 1 / ε := by
    field_simp
    ring
  rw [← hdiv, Real.log_div h1ε.ne' hε.ne']
  ring

theorem bosonicEntropy_pos {x : ℝ} (hx : 1 / 2 < x) : 0 < bosonicEntropy x := by
  let ε : ℝ := x - 1 / 2
  have hε : 0 < ε := sub_pos.mpr hx
  have hx_eq : x = 1 / 2 + ε := by simp [ε]
  rw [hx_eq, bosonicEntropy_eq_log_add hε]
  have h1 : 0 < Real.log (1 + ε) := Real.log_pos (by linarith)
  have h2 : 0 < Real.log (1 + 1 / ε) := Real.log_pos (by linarith [div_pos one_pos hε])
  linarith [mul_pos hε h2]

theorem bosonicEntropy_nonneg {x : ℝ} (hx : 1 / 2 ≤ x) : 0 ≤ bosonicEntropy x := by
  rcases eq_or_lt_of_le hx with h | hlt
  · rw [← h, bosonicEntropy_half]
  · exact (bosonicEntropy_pos hlt).le

theorem bosonicEntropy_eq_zero_iff {x : ℝ} (hx : 1 / 2 ≤ x) :
    bosonicEntropy x = 0 ↔ x = 1 / 2 := by
  constructor
  · intro h
    rcases eq_or_lt_of_le hx with h' | hlt
    · exact h'.symm
    · exact absurd h (bosonicEntropy_pos hlt).ne'
  · rintro rfl
    exact bosonicEntropy_half

private lemma bosonicEntropy_hasDerivAt {x : ℝ} (hx : 1 / 2 < x) :
    HasDerivAt bosonicEntropy (Real.log (x + 1 / 2) - Real.log (x - 1 / 2)) x := by
  have hp : x + 1 / 2 ≠ 0 := by linarith
  have hm : x - 1 / 2 ≠ 0 := by linarith
  have hd1 : HasDerivAt (fun t : ℝ => t + 1 / 2) 1 x := (hasDerivAt_id x).add_const (1 / 2)
  have hd2 : HasDerivAt (fun t : ℝ => t - 1 / 2) 1 x := (hasDerivAt_id x).sub_const (1 / 2)
  have hlog1 : HasDerivAt (fun t : ℝ => Real.log (t + 1 / 2)) (1 / (x + 1 / 2)) x := hd1.log hp
  have hlog2 : HasDerivAt (fun t : ℝ => Real.log (t - 1 / 2)) (1 / (x - 1 / 2)) x := hd2.log hm
  have hmul1 := hd1.mul hlog1
  have hmul2 := hd2.mul hlog2
  have hsub := hmul1.sub hmul2
  refine (hsub.congr_deriv ?_).congr_of_eventuallyEq (Filter.Eventually.of_forall fun _ => rfl)
  rw [one_mul, one_mul, mul_one_div_cancel hp, mul_one_div_cancel hm]
  ring

theorem bosonicEntropy_strictMonoOn :
    StrictMonoOn bosonicEntropy (Set.Ici (1 / 2)) := by
  have hIoi : StrictMonoOn bosonicEntropy (Set.Ioi (1 / 2)) := by
    apply strictMonoOn_of_deriv_pos (convex_Ioi (1 / 2))
    · intro x hx
      have hx' : 1 / 2 < x := by simpa using hx
      exact (bosonicEntropy_hasDerivAt hx').continuousAt.continuousWithinAt
    · intro x hx
      have hx' : 1 / 2 < x := by simpa using hx
      rw [(bosonicEntropy_hasDerivAt hx').deriv]
      exact sub_pos.mpr (Real.log_lt_log (by linarith) (by linarith))
  intro x hx y hy hxy
  rcases eq_or_lt_of_le (show (1 / 2 : ℝ) ≤ x from hx) with h | hxlt
  · rw [← h, bosonicEntropy_half]
    exact bosonicEntropy_pos (by linarith)
  · exact hIoi hxlt (lt_trans hxlt hxy) hxy

private lemma log_one_add_le_two_sqrt {t : ℝ} (ht : 0 ≤ t) :
    Real.log (1 + t) ≤ 2 * Real.sqrt t := by
  have h1t : 0 < 1 + t := by linarith
  have hsqrt_pos : 0 < Real.sqrt (1 + t) := Real.sqrt_pos.mpr h1t
  have hlog : Real.log (1 + t) = 2 * Real.log (Real.sqrt (1 + t)) := by
    rw [show (2 : ℝ) = ((2 : ℕ) : ℝ) by norm_num, ← Real.log_pow, Real.sq_sqrt h1t.le]
  have hlin : Real.log (Real.sqrt (1 + t)) ≤ Real.sqrt (1 + t) - 1 :=
    Real.log_le_sub_one_of_pos hsqrt_pos
  have htri : Real.sqrt (1 + t) ≤ 1 + Real.sqrt t := by
    apply (sq_le_sq₀ hsqrt_pos.le (by positivity)).mp
    rw [Real.sq_sqrt h1t.le]
    nlinarith [Real.sq_sqrt ht, Real.sqrt_nonneg t]
  linarith

theorem bosonicEntropy_le_four_sqrt {x : ℝ} (hx : 1 / 2 ≤ x) :
    bosonicEntropy x ≤ 4 * Real.sqrt (x ^ 2 - 1 / 4) := by
  rcases eq_or_lt_of_le hx with h | hxlt
  · rw [← h, bosonicEntropy_half]
    norm_num
  · let ε : ℝ := x - 1 / 2
    have hε : 0 < ε := sub_pos.mpr hxlt
    have hx_eq : x = 1 / 2 + ε := by simp [ε]
    rw [hx_eq, bosonicEntropy_eq_log_add hε]
    have hA : Real.log (1 + ε) ≤ 2 * Real.sqrt ε := log_one_add_le_two_sqrt hε.le
    have hB : Real.log (1 + 1 / ε) ≤ 2 * Real.sqrt (1 / ε) :=
      log_one_add_le_two_sqrt (div_nonneg zero_le_one hε.le)
    have hmul : ε * Real.sqrt (1 / ε) = Real.sqrt ε := by
      rw [Real.sqrt_div zero_le_one, Real.sqrt_one]
      have hs : 0 < Real.sqrt ε := Real.sqrt_pos.mpr hε
      calc ε * (1 / Real.sqrt ε) = (Real.sqrt ε * Real.sqrt ε) * (1 / Real.sqrt ε) := by
            rw [Real.mul_self_sqrt hε.le]
        _ = Real.sqrt ε := by field_simp [hs.ne']
    have h4 : Real.log (1 + ε) + ε * Real.log (1 + 1 / ε) ≤ 4 * Real.sqrt ε := by
      have hB' := mul_le_mul_of_nonneg_left hB hε.le
      nlinarith [hmul]
    have hε_le : ε ≤ (1 / 2 + ε) ^ 2 - 1 / 4 := by
      nlinarith [hε]
    exact h4.trans (mul_le_mul_of_nonneg_left (Real.sqrt_le_sqrt hε_le) (by norm_num))

end DotProduct.QuantumInfo
