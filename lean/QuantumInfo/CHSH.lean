import QuantumInfo.Basic

/-!
# CHSH Inequality, Landau's Identity, Tsirelson's Bound, and Bell Violation

1. Classical CHSH bound (pointwise and over arbitrary probability spaces).
2. Landau's identity and Tsirelson's `2 * √2` operator norm and expectation bounds.
3. Explicit `2 * √2` quantum Bell violation in `H ⊗̂ H` for any complete complex
   Hilbert space `H` with two orthonormal vectors.
-/

namespace DotProduct.QuantumInfo

open MeasureTheory Submodule UniformSpace
open scoped InnerProductSpace TensorProduct

section ClassicalCHSH

/-- Pointwise classical CHSH bound: for `a₀, a₁, b₀, b₁ ∈ [-1, 1]`,
`|a₀ b₀ + a₀ b₁ + a₁ b₀ - a₁ b₁| ≤ 2`. -/
theorem classical_chsh_pointwise {a₀ a₁ b₀ b₁ : ℝ}
    (ha₀ : a₀ ∈ Set.Icc (-1 : ℝ) 1) (ha₁ : a₁ ∈ Set.Icc (-1 : ℝ) 1)
    (hb₀ : b₀ ∈ Set.Icc (-1 : ℝ) 1) (hb₁ : b₁ ∈ Set.Icc (-1 : ℝ) 1) :
    |a₀ * b₀ + a₀ * b₁ + a₁ * b₀ - a₁ * b₁| ≤ 2 := by
  have h_id : a₀ * b₀ + a₀ * b₁ + a₁ * b₀ - a₁ * b₁ = a₀ * (b₀ + b₁) + a₁ * (b₀ - b₁) := by
    ring
  rw [h_id]
  have h1 : |a₀ * (b₀ + b₁)| ≤ |b₀ + b₁| := by
    rw [abs_mul]
    exact mul_le_of_le_one_left (abs_nonneg _) (abs_le.mpr ha₀)
  have h2 : |a₁ * (b₀ - b₁)| ≤ |b₀ - b₁| := by
    rw [abs_mul]
    exact mul_le_of_le_one_left (abs_nonneg _) (abs_le.mpr ha₁)
  have h3 : |b₀ + b₁| + |b₀ - b₁| ≤ 2 := by
    rcases le_total 0 (b₀ + b₁) with hp | hn <;> rcases le_total 0 (b₀ - b₁) with hmp | hmn
    · rw [abs_of_nonneg hp, abs_of_nonneg hmp]; linarith [hb₀.2]
    · rw [abs_of_nonneg hp, abs_of_nonpos hmn]; linarith [hb₁.2]
    · rw [abs_of_nonpos hn, abs_of_nonneg hmp]; linarith [hb₁.1]
    · rw [abs_of_nonpos hn, abs_of_nonpos hmn]; linarith [hb₀.1]
  linarith [abs_add_le (a₀ * (b₀ + b₁)) (a₁ * (b₀ - b₁))]

/-- Classical CHSH bound over an arbitrary probability space `(Ω, μ)`:
the expectation of `a₀ b₀ + a₀ b₁ + a₁ b₀ - a₁ b₁` for measurable random variables
valued in `[-1, 1]` has absolute value at most `2`. -/
theorem classical_chsh_bound {Ω : Type*} [MeasurableSpace Ω] (μ : Measure Ω)
    [IsProbabilityMeasure μ] {a₀ a₁ b₀ b₁ : Ω → ℝ}
    (ha₀m : Measurable a₀) (ha₁m : Measurable a₁)
    (hb₀m : Measurable b₀) (hb₁m : Measurable b₁)
    (ha₀ : ∀ ω, a₀ ω ∈ Set.Icc (-1 : ℝ) 1)
    (ha₁ : ∀ ω, a₁ ω ∈ Set.Icc (-1 : ℝ) 1)
    (hb₀ : ∀ ω, b₀ ω ∈ Set.Icc (-1 : ℝ) 1)
    (hb₁ : ∀ ω, b₁ ω ∈ Set.Icc (-1 : ℝ) 1) :
    |∫ ω, (a₀ ω * b₀ ω + a₀ ω * b₁ ω + a₁ ω * b₀ ω - a₁ ω * b₁ ω) ∂μ| ≤ 2 := by
  let f : Ω → ℝ := fun ω => a₀ ω * b₀ ω + a₀ ω * b₁ ω + a₁ ω * b₀ ω - a₁ ω * b₁ ω
  have hf_meas : Measurable f :=
    (((ha₀m.mul hb₀m).add (ha₀m.mul hb₁m)).add (ha₁m.mul hb₀m)).sub (ha₁m.mul hb₁m)
  have hf_bound : ∀ ω, ‖f ω‖ ≤ 2 := fun ω => by
    rw [Real.norm_eq_abs]
    exact classical_chsh_pointwise (ha₀ ω) (ha₁ ω) (hb₀ ω) (hb₁ ω)
  have hf_int : Integrable f μ :=
    Integrable.of_bound hf_meas.aestronglyMeasurable 2 (ae_of_all μ hf_bound)
  have h_le : ‖∫ ω, f ω ∂μ‖ ≤ ∫ ω, ‖f ω‖ ∂μ := norm_integral_le_integral_norm f
  have h_mono : ∫ ω, ‖f ω‖ ∂μ ≤ ∫ _ : Ω, (2 : ℝ) ∂μ :=
    integral_mono hf_int.norm (integrable_const (2 : ℝ)) hf_bound
  have h_const : ∫ _ : Ω, (2 : ℝ) ∂μ = 2 := by
    simp [integral_const, Measure.real, measure_univ]
  rw [← Real.norm_eq_abs]
  exact h_le.trans (h_mono.trans_eq h_const)

end ClassicalCHSH

section Tsirelson

variable {H : Type*} [NormedAddCommGroup H] [InnerProductSpace ℂ H] [CompleteSpace H]

/-- The CHSH operator `A₀ B₀ + A₀ B₁ + A₁ B₀ - A₁ B₁` on a complex Hilbert space `H`. -/
noncomputable def chshOp (A₀ A₁ B₀ B₁ : H →L[ℂ] H) : H →L[ℂ] H :=
  A₀ * B₀ + A₀ * B₁ + A₁ * B₀ - A₁ * B₁

omit [CompleteSpace H] in
/-- Landau's identity: for involutive operators `A₀, A₁, B₀, B₁` such that every `Aᵢ`
commutes with every `Bⱼ`,
`S * S = (4 : ℂ) • 1 - (A₀ * A₁ - A₁ * A₀) * (B₀ * B₁ - B₁ * B₀)`. -/
theorem landau_identity {A₀ A₁ B₀ B₁ : H →L[ℂ] H}
    (hA₀ : A₀ * A₀ = 1) (hA₁ : A₁ * A₁ = 1) (hB₀ : B₀ * B₀ = 1) (hB₁ : B₁ * B₁ = 1)
    (hAB₀₀ : A₀ * B₀ = B₀ * A₀) (hAB₀₁ : A₀ * B₁ = B₁ * A₀)
    (hAB₁₀ : A₁ * B₀ = B₀ * A₁) (hAB₁₁ : A₁ * B₁ = B₁ * A₁) :
    chshOp A₀ A₁ B₀ B₁ * chshOp A₀ A₁ B₀ B₁ =
      (4 : ℂ) • (1 : H →L[ℂ] H) - (A₀ * A₁ - A₁ * A₀) * (B₀ * B₁ - B₁ * B₀) := by
  unfold chshOp
  have h4 : (4 : ℂ) • (1 : H →L[ℂ] H) = 1 + 1 + 1 + 1 := by
    ext x
    change (4 : ℂ) • x = x + x + x + x
    module
  rw [h4]
  simp only [add_mul, mul_add, sub_mul, mul_sub]
  have h00 : A₀ * B₀ * (A₀ * B₀) = 1 := by
    calc A₀ * B₀ * (A₀ * B₀) = A₀ * (B₀ * A₀) * B₀ := by simp only [mul_assoc]
      _ = A₀ * (A₀ * B₀) * B₀ := by rw [hAB₀₀]
      _ = (A₀ * A₀) * (B₀ * B₀) := by simp only [mul_assoc]
      _ = 1 := by rw [hA₀, hB₀, mul_one]
  have h01 : A₀ * B₀ * (A₀ * B₁) = B₀ * B₁ := by
    calc A₀ * B₀ * (A₀ * B₁) = A₀ * (B₀ * A₀) * B₁ := by simp only [mul_assoc]
      _ = A₀ * (A₀ * B₀) * B₁ := by rw [hAB₀₀]
      _ = (A₀ * A₀) * (B₀ * B₁) := by simp only [mul_assoc]
      _ = B₀ * B₁ := by rw [hA₀, one_mul]
  have h02 : A₀ * B₀ * (A₁ * B₀) = A₀ * A₁ := by
    calc A₀ * B₀ * (A₁ * B₀) = A₀ * (B₀ * A₁) * B₀ := by simp only [mul_assoc]
      _ = A₀ * (A₁ * B₀) * B₀ := by rw [hAB₁₀]
      _ = (A₀ * A₁) * (B₀ * B₀) := by simp only [mul_assoc]
      _ = A₀ * A₁ := by rw [hB₀, mul_one]
  have h03 : A₀ * B₀ * (A₁ * B₁) = A₀ * A₁ * (B₀ * B₁) := by
    calc A₀ * B₀ * (A₁ * B₁) = A₀ * (B₀ * A₁) * B₁ := by simp only [mul_assoc]
      _ = A₀ * (A₁ * B₀) * B₁ := by rw [hAB₁₀]
      _ = A₀ * A₁ * (B₀ * B₁) := by simp only [mul_assoc]
  have h10 : A₀ * B₁ * (A₀ * B₀) = B₁ * B₀ := by
    calc A₀ * B₁ * (A₀ * B₀) = A₀ * (B₁ * A₀) * B₀ := by simp only [mul_assoc]
      _ = A₀ * (A₀ * B₁) * B₀ := by rw [hAB₀₁]
      _ = (A₀ * A₀) * (B₁ * B₀) := by simp only [mul_assoc]
      _ = B₁ * B₀ := by rw [hA₀, one_mul]
  have h11 : A₀ * B₁ * (A₀ * B₁) = 1 := by
    calc A₀ * B₁ * (A₀ * B₁) = A₀ * (B₁ * A₀) * B₁ := by simp only [mul_assoc]
      _ = A₀ * (A₀ * B₁) * B₁ := by rw [hAB₀₁]
      _ = (A₀ * A₀) * (B₁ * B₁) := by simp only [mul_assoc]
      _ = 1 := by rw [hA₀, hB₁, mul_one]
  have h12 : A₀ * B₁ * (A₁ * B₀) = A₀ * A₁ * (B₁ * B₀) := by
    calc A₀ * B₁ * (A₁ * B₀) = A₀ * (B₁ * A₁) * B₀ := by simp only [mul_assoc]
      _ = A₀ * (A₁ * B₁) * B₀ := by rw [hAB₁₁]
      _ = A₀ * A₁ * (B₁ * B₀) := by simp only [mul_assoc]
  have h13 : A₀ * B₁ * (A₁ * B₁) = A₀ * A₁ := by
    calc A₀ * B₁ * (A₁ * B₁) = A₀ * (B₁ * A₁) * B₁ := by simp only [mul_assoc]
      _ = A₀ * (A₁ * B₁) * B₁ := by rw [hAB₁₁]
      _ = (A₀ * A₁) * (B₁ * B₁) := by simp only [mul_assoc]
      _ = A₀ * A₁ := by rw [hB₁, mul_one]
  have h20 : A₁ * B₀ * (A₀ * B₀) = A₁ * A₀ := by
    calc A₁ * B₀ * (A₀ * B₀) = A₁ * (B₀ * A₀) * B₀ := by simp only [mul_assoc]
      _ = A₁ * (A₀ * B₀) * B₀ := by rw [hAB₀₀]
      _ = (A₁ * A₀) * (B₀ * B₀) := by simp only [mul_assoc]
      _ = A₁ * A₀ := by rw [hB₀, mul_one]
  have h21 : A₁ * B₀ * (A₀ * B₁) = A₁ * A₀ * (B₀ * B₁) := by
    calc A₁ * B₀ * (A₀ * B₁) = A₁ * (B₀ * A₀) * B₁ := by simp only [mul_assoc]
      _ = A₁ * (A₀ * B₀) * B₁ := by rw [hAB₀₀]
      _ = A₁ * A₀ * (B₀ * B₁) := by simp only [mul_assoc]
  have h22 : A₁ * B₀ * (A₁ * B₀) = 1 := by
    calc A₁ * B₀ * (A₁ * B₀) = A₁ * (B₀ * A₁) * B₀ := by simp only [mul_assoc]
      _ = A₁ * (A₁ * B₀) * B₀ := by rw [hAB₁₀]
      _ = (A₁ * A₁) * (B₀ * B₀) := by simp only [mul_assoc]
      _ = 1 := by rw [hA₁, hB₀, mul_one]
  have h23 : A₁ * B₀ * (A₁ * B₁) = B₀ * B₁ := by
    calc A₁ * B₀ * (A₁ * B₁) = A₁ * (B₀ * A₁) * B₁ := by simp only [mul_assoc]
      _ = A₁ * (A₁ * B₀) * B₁ := by rw [hAB₁₀]
      _ = (A₁ * A₁) * (B₀ * B₁) := by simp only [mul_assoc]
      _ = B₀ * B₁ := by rw [hA₁, one_mul]
  have h30 : A₁ * B₁ * (A₀ * B₀) = A₁ * A₀ * (B₁ * B₀) := by
    calc A₁ * B₁ * (A₀ * B₀) = A₁ * (B₁ * A₀) * B₀ := by simp only [mul_assoc]
      _ = A₁ * (A₀ * B₁) * B₀ := by rw [hAB₀₁]
      _ = A₁ * A₀ * (B₁ * B₀) := by simp only [mul_assoc]
  have h31 : A₁ * B₁ * (A₀ * B₁) = A₁ * A₀ := by
    calc A₁ * B₁ * (A₀ * B₁) = A₁ * (B₁ * A₀) * B₁ := by simp only [mul_assoc]
      _ = A₁ * (A₀ * B₁) * B₁ := by rw [hAB₀₁]
      _ = (A₁ * A₀) * (B₁ * B₁) := by simp only [mul_assoc]
      _ = A₁ * A₀ := by rw [hB₁, mul_one]
  have h32 : A₁ * B₁ * (A₁ * B₀) = B₁ * B₀ := by
    calc A₁ * B₁ * (A₁ * B₀) = A₁ * (B₁ * A₁) * B₀ := by simp only [mul_assoc]
      _ = A₁ * (A₁ * B₁) * B₀ := by rw [hAB₁₁]
      _ = (A₁ * A₁) * (B₁ * B₀) := by simp only [mul_assoc]
      _ = B₁ * B₀ := by rw [hA₁, one_mul]
  have h33 : A₁ * B₁ * (A₁ * B₁) = 1 := by
    calc A₁ * B₁ * (A₁ * B₁) = A₁ * (B₁ * A₁) * B₁ := by simp only [mul_assoc]
      _ = A₁ * (A₁ * B₁) * B₁ := by rw [hAB₁₁]
      _ = (A₁ * A₁) * (B₁ * B₁) := by simp only [mul_assoc]
      _ = 1 := by rw [hA₁, hB₁, mul_one]
  rw [h00, h01, h02, h03, h10, h11, h12, h13, h20, h21, h22, h23, h30, h31, h32, h33]
  abel

private lemma norm_le_one_of_sq_eq_one_of_isSelfAdjoint {T : H →L[ℂ] H}
    (hT : T * T = 1) (hsT : IsSelfAdjoint T) : ‖T‖ ≤ 1 := by
  refine ContinuousLinearMap.opNorm_le_bound _ zero_le_one fun x => ?_
  have hadj : T.adjoint = T := hsT.adjoint_eq
  have hsq : ‖T x‖ ^ 2 = ‖x‖ ^ 2 := by
    have h1 : inner ℂ (T x) (T x) = inner ℂ x x := by
      calc inner ℂ (T x) (T x) = inner ℂ x (T.adjoint (T x)) := by
            rw [ContinuousLinearMap.adjoint_inner_right]
        _ = inner ℂ x ((T * T) x) := by rw [hadj]; rfl
        _ = inner ℂ x x := by rw [hT]; rfl
    have hre := congrArg Complex.re h1
    simp only [inner_self_eq_norm_sq_to_K, RCLike.ofReal_eq_complex_ofReal,
      ← Complex.ofReal_pow, Complex.ofReal_re] at hre
    exact hre
  have hnorm : ‖T x‖ = ‖x‖ :=
    (sq_eq_sq₀ (norm_nonneg _) (norm_nonneg _)).mp hsq
  rw [hnorm, one_mul]

private lemma chshOp_isSelfAdjoint {A₀ A₁ B₀ B₁ : H →L[ℂ] H}
    (hsA₀ : IsSelfAdjoint A₀) (hsA₁ : IsSelfAdjoint A₁)
    (hsB₀ : IsSelfAdjoint B₀) (hsB₁ : IsSelfAdjoint B₁)
    (hAB₀₀ : A₀ * B₀ = B₀ * A₀) (hAB₀₁ : A₀ * B₁ = B₁ * A₀)
    (hAB₁₀ : A₁ * B₀ = B₀ * A₁) (hAB₁₁ : A₁ * B₁ = B₁ * A₁) :
    IsSelfAdjoint (chshOp A₀ A₁ B₀ B₁) := by
  unfold IsSelfAdjoint chshOp
  simp only [star_add, star_sub, star_mul, hsA₀.star_eq, hsA₁.star_eq, hsB₀.star_eq,
    hsB₁.star_eq]
  rw [← hAB₀₀, ← hAB₀₁, ← hAB₁₀, ← hAB₁₁]

/-- Tsirelson's operator-norm bound: `‖chshOp A₀ A₁ B₀ B₁‖ ≤ 2 * √2` for any
self-adjoint involutions `A₀, A₁, B₀, B₁` with `[Aᵢ, Bⱼ] = 0`. -/
theorem tsirelson_norm_bound {A₀ A₁ B₀ B₁ : H →L[ℂ] H}
    (hA₀ : A₀ * A₀ = 1) (hA₁ : A₁ * A₁ = 1) (hB₀ : B₀ * B₀ = 1) (hB₁ : B₁ * B₁ = 1)
    (hsA₀ : IsSelfAdjoint A₀) (hsA₁ : IsSelfAdjoint A₁)
    (hsB₀ : IsSelfAdjoint B₀) (hsB₁ : IsSelfAdjoint B₁)
    (hAB₀₀ : A₀ * B₀ = B₀ * A₀) (hAB₀₁ : A₀ * B₁ = B₁ * A₀)
    (hAB₁₀ : A₁ * B₀ = B₀ * A₁) (hAB₁₁ : A₁ * B₁ = B₁ * A₁) :
    ‖chshOp A₀ A₁ B₀ B₁‖ ≤ 2 * Real.sqrt 2 := by
  set S := chshOp A₀ A₁ B₀ B₁
  have hnA₀ : ‖A₀‖ ≤ 1 := norm_le_one_of_sq_eq_one_of_isSelfAdjoint hA₀ hsA₀
  have hnA₁ : ‖A₁‖ ≤ 1 := norm_le_one_of_sq_eq_one_of_isSelfAdjoint hA₁ hsA₁
  have hnB₀ : ‖B₀‖ ≤ 1 := norm_le_one_of_sq_eq_one_of_isSelfAdjoint hB₀ hsB₀
  have hnB₁ : ‖B₁‖ ≤ 1 := norm_le_one_of_sq_eq_one_of_isSelfAdjoint hB₁ hsB₁
  have hcommA : ‖A₀ * A₁ - A₁ * A₀‖ ≤ 2 := by
    calc ‖A₀ * A₁ - A₁ * A₀‖ ≤ ‖A₀ * A₁‖ + ‖A₁ * A₀‖ := norm_sub_le _ _
      _ ≤ ‖A₀‖ * ‖A₁‖ + ‖A₁‖ * ‖A₀‖ :=
          add_le_add (ContinuousLinearMap.opNorm_comp_le _ _) (ContinuousLinearMap.opNorm_comp_le _ _)
      _ ≤ 1 * 1 + 1 * 1 := by nlinarith [norm_nonneg A₀, norm_nonneg A₁]
      _ = 2 := by norm_num
  have hcommB : ‖B₀ * B₁ - B₁ * B₀‖ ≤ 2 := by
    calc ‖B₀ * B₁ - B₁ * B₀‖ ≤ ‖B₀ * B₁‖ + ‖B₁ * B₀‖ := norm_sub_le _ _
      _ ≤ ‖B₀‖ * ‖B₁‖ + ‖B₁‖ * ‖B₀‖ :=
          add_le_add (ContinuousLinearMap.opNorm_comp_le _ _) (ContinuousLinearMap.opNorm_comp_le _ _)
      _ ≤ 1 * 1 + 1 * 1 := by nlinarith [norm_nonneg B₀, norm_nonneg B₁]
      _ = 2 := by norm_num
  have hSS_norm : ‖S * S‖ ≤ 8 := by
    rw [landau_identity hA₀ hA₁ hB₀ hB₁ hAB₀₀ hAB₀₁ hAB₁₀ hAB₁₁]
    have h1_le : ‖(1 : H →L[ℂ] H)‖ ≤ 1 :=
      ContinuousLinearMap.opNorm_le_bound _ zero_le_one fun x => by simp
    have h4 : ‖(4 : ℂ) • (1 : H →L[ℂ] H)‖ ≤ 4 := by
      calc ‖(4 : ℂ) • (1 : H →L[ℂ] H)‖
          = ‖(4 : ℂ)‖ * ‖(1 : H →L[ℂ] H)‖ := norm_smul _ _
        _ ≤ 4 * 1 := by
          have h4n : ‖(4 : ℂ)‖ = 4 := by norm_num
          rw [h4n]
          exact mul_le_mul_of_nonneg_left h1_le (by norm_num)
        _ = 4 := by norm_num
    have hprod : ‖(A₀ * A₁ - A₁ * A₀) * (B₀ * B₁ - B₁ * B₀)‖ ≤ 4 := by
      calc ‖(A₀ * A₁ - A₁ * A₀) * (B₀ * B₁ - B₁ * B₀)‖
          ≤ ‖A₀ * A₁ - A₁ * A₀‖ * ‖B₀ * B₁ - B₁ * B₀‖ := ContinuousLinearMap.opNorm_comp_le _ _
        _ ≤ 2 * 2 := mul_le_mul hcommA hcommB (norm_nonneg _) (by norm_num)
        _ = 4 := by norm_num
    calc ‖(4 : ℂ) • (1 : H →L[ℂ] H) - (A₀ * A₁ - A₁ * A₀) * (B₀ * B₁ - B₁ * B₀)‖
        ≤ ‖(4 : ℂ) • (1 : H →L[ℂ] H)‖ + ‖(A₀ * A₁ - A₁ * A₀) * (B₀ * B₁ - B₁ * B₀)‖ :=
          norm_sub_le _ _
      _ ≤ 4 + 4 := add_le_add h4 hprod
      _ = 8 := by norm_num
  have hS_sa : IsSelfAdjoint S :=
    chshOp_isSelfAdjoint hsA₀ hsA₁ hsB₀ hsB₁ hAB₀₀ hAB₀₁ hAB₁₀ hAB₁₁
  have hadj : S.adjoint = S := hS_sa.adjoint_eq
  refine ContinuousLinearMap.opNorm_le_bound _ (by positivity) fun x => ?_
  have hsq : ‖S x‖ ^ 2 ≤ (2 * Real.sqrt 2 * ‖x‖) ^ 2 := by
    have hinner : ‖S x‖ ^ 2 = (inner ℂ x ((S * S) x)).re := by
      have h1 : inner ℂ (S x) (S x) = inner ℂ x ((S * S) x) := by
        calc inner ℂ (S x) (S x) = inner ℂ x (S.adjoint (S x)) := by
              rw [ContinuousLinearMap.adjoint_inner_right]
          _ = inner ℂ x ((S * S) x) := by rw [hadj]; rfl
      have hre := congrArg Complex.re h1
      simp only [inner_self_eq_norm_sq_to_K, RCLike.ofReal_eq_complex_ofReal,
        ← Complex.ofReal_pow, Complex.ofReal_re] at hre
      exact hre
    calc ‖S x‖ ^ 2 = (inner ℂ x ((S * S) x)).re := hinner
      _ ≤ ‖inner ℂ x ((S * S) x)‖ := Complex.re_le_norm _
      _ ≤ ‖x‖ * ‖(S * S) x‖ := norm_inner_le_norm _ _
      _ ≤ ‖x‖ * (‖S * S‖ * ‖x‖) :=
          mul_le_mul_of_nonneg_left (ContinuousLinearMap.le_opNorm _ _) (norm_nonneg _)
      _ ≤ ‖x‖ * (8 * ‖x‖) :=
          mul_le_mul_of_nonneg_left (mul_le_mul_of_nonneg_right hSS_norm (norm_nonneg _)) (norm_nonneg _)
      _ = (2 * Real.sqrt 2 * ‖x‖) ^ 2 := by
          have h8 : (2 * Real.sqrt 2) ^ 2 = 8 := by
            rw [mul_pow, Real.sq_sqrt (by norm_num)]; norm_num
          nlinarith [h8]
  exact (sq_le_sq₀ (norm_nonneg _) (by positivity)).mp hsq

/-- Tsirelson's expectation bound: for every unit vector `ψ : H`,
`|(inner ℂ ψ (chshOp A₀ A₁ B₀ B₁ ψ)).re| ≤ 2 * √2`. -/
theorem tsirelson_expectation_bound {A₀ A₁ B₀ B₁ : H →L[ℂ] H}
    (hA₀ : A₀ * A₀ = 1) (hA₁ : A₁ * A₁ = 1) (hB₀ : B₀ * B₀ = 1) (hB₁ : B₁ * B₁ = 1)
    (hsA₀ : IsSelfAdjoint A₀) (hsA₁ : IsSelfAdjoint A₁)
    (hsB₀ : IsSelfAdjoint B₀) (hsB₁ : IsSelfAdjoint B₁)
    (hAB₀₀ : A₀ * B₀ = B₀ * A₀) (hAB₀₁ : A₀ * B₁ = B₁ * A₀)
    (hAB₁₀ : A₁ * B₀ = B₀ * A₁) (hAB₁₁ : A₁ * B₁ = B₁ * A₁)
    {ψ : H} (hψ : ‖ψ‖ = 1) :
    |(inner ℂ ψ (chshOp A₀ A₁ B₀ B₁ ψ)).re| ≤ 2 * Real.sqrt 2 := by
  calc |(inner ℂ ψ (chshOp A₀ A₁ B₀ B₁ ψ)).re|
      ≤ ‖inner ℂ ψ (chshOp A₀ A₁ B₀ B₁ ψ)‖ := Complex.abs_re_le_norm _
    _ ≤ ‖ψ‖ * ‖chshOp A₀ A₁ B₀ B₁ ψ‖ := norm_inner_le_norm _ _
    _ ≤ ‖ψ‖ * (‖chshOp A₀ A₁ B₀ B₁‖ * ‖ψ‖) :=
        mul_le_mul_of_nonneg_left (ContinuousLinearMap.le_opNorm _ _) (norm_nonneg _)
    _ = ‖chshOp A₀ A₁ B₀ B₁‖ := by rw [hψ]; ring
    _ ≤ 2 * Real.sqrt 2 :=
        tsirelson_norm_bound hA₀ hA₁ hB₀ hB₁ hsA₀ hsA₁ hsB₀ hsB₁ hAB₀₀ hAB₀₁ hAB₁₀ hAB₁₁

end Tsirelson

section BellViolation

variable {H : Type*} [NormedAddCommGroup H] [InnerProductSpace ℂ H]

/-- Continuous linear map `y ↦ tensorPure v y` from `H` into `H ⊗̂ H`. -/
private noncomputable def leftEmbed (v : H) : H →L[ℂ] Completion (H ⊗[ℂ] H) :=
  LinearMap.mkContinuous
    { toFun := fun y => tensorPure v y
      map_add' := fun y₁ y₂ => tensorPure_add_right v y₁ y₂
      map_smul' := fun c y => tensorPure_smul_right c v y }
    ‖v‖ (fun y => by simp)

private lemma leftEmbed_apply (v y : H) : leftEmbed v y = tensorPure v y := rfl

/-- Continuous linear map `x ↦ tensorPure x v` from `H` into `H ⊗̂ H`. -/
private noncomputable def rightEmbed (v : H) : H →L[ℂ] Completion (H ⊗[ℂ] H) :=
  LinearMap.mkContinuous
    { toFun := fun x => tensorPure x v
      map_add' := fun x₁ x₂ => tensorPure_add_left x₁ x₂ v
      map_smul' := fun c x => tensorPure_smul_left c x v }
    ‖v‖ (fun x => by simp [mul_comm])

private lemma rightEmbed_apply (v x : H) : rightEmbed v x = tensorPure x v := rfl

private noncomputable def leftContractMap (u : H) : (H ⊗[ℂ] H) →ₗ[ℂ] H :=
  TensorProduct.lift
    { toFun := fun x =>
        { toFun := fun y => inner ℂ u x • y
          map_add' := fun y₁ y₂ => smul_add _ _ _
          map_smul' := fun c y => by simp [smul_smul, mul_comm] }
      map_add' := fun x₁ x₂ => by
        ext y; simp [add_smul]
      map_smul' := fun c x => by
        ext y; simp [smul_smul] }

private lemma leftContractMap_tmul (u x y : H) :
    leftContractMap u (x ⊗ₜ[ℂ] y) = inner ℂ u x • y := rfl

private lemma inner_leftContractMap (u w : H) (t : H ⊗[ℂ] H) :
    inner ℂ w (leftContractMap u t) = inner ℂ (u ⊗ₜ[ℂ] w) t := by
  refine TensorProduct.inductionOn t (fun x y => ?_) (fun t₁ t₂ h₁ h₂ => ?_)
  · rw [leftContractMap_tmul, inner_smul_right, TensorProduct.inner_tmul, mul_comm]
  · simp only [map_add, inner_add_right, h₁, h₂]

private noncomputable def leftContractCLM (u : H) : (H ⊗[ℂ] H) →L[ℂ] H :=
  LinearMap.mkContinuous (leftContractMap u) ‖u‖ fun t => by
    by_cases ht : leftContractMap u t = 0
    · simp [ht]; positivity
    · have hself : ‖leftContractMap u t‖ ^ 2 =
          (inner ℂ (leftContractMap u t) (leftContractMap u t)).re := by
        simp only [inner_self_eq_norm_sq_to_K, RCLike.ofReal_eq_complex_ofReal,
          ← Complex.ofReal_pow, Complex.ofReal_re]
      have hsq : ‖leftContractMap u t‖ ^ 2 ≤ ‖u‖ * ‖leftContractMap u t‖ * ‖t‖ := by
        calc ‖leftContractMap u t‖ ^ 2
            = (inner ℂ (u ⊗ₜ[ℂ] leftContractMap u t) t).re := by
              rw [hself, inner_leftContractMap]
          _ ≤ ‖inner ℂ (u ⊗ₜ[ℂ] leftContractMap u t) t‖ := Complex.re_le_norm _
          _ = ‖inner ℂ (tensorPure u (leftContractMap u t)) (t : Completion (H ⊗[ℂ] H))‖ := by
              rw [tensorPure, Completion.inner_coe]
          _ ≤ ‖tensorPure u (leftContractMap u t)‖ * ‖(t : Completion (H ⊗[ℂ] H))‖ :=
              norm_inner_le_norm _ _
          _ = ‖u‖ * ‖leftContractMap u t‖ * ‖t‖ := by
              rw [norm_tensorPure, Completion.norm_coe]
      have hpos : 0 < ‖leftContractMap u t‖ := norm_pos_iff.mpr ht
      nlinarith

private noncomputable def rightContractMap (u : H) : (H ⊗[ℂ] H) →ₗ[ℂ] H :=
  TensorProduct.lift
    { toFun := fun x =>
        { toFun := fun y => inner ℂ u y • x
          map_add' := fun y₁ y₂ => by simp [add_smul]
          map_smul' := fun c y => by simp [smul_smul] }
      map_add' := fun x₁ x₂ => by
        ext y; simp [smul_add]
      map_smul' := fun c x => by
        ext y; simp [smul_smul, mul_comm] }

private lemma rightContractMap_tmul (u x y : H) :
    rightContractMap u (x ⊗ₜ[ℂ] y) = inner ℂ u y • x := rfl

private lemma inner_rightContractMap (u w : H) (t : H ⊗[ℂ] H) :
    inner ℂ w (rightContractMap u t) = inner ℂ (w ⊗ₜ[ℂ] u) t := by
  refine TensorProduct.inductionOn t (fun x y => ?_) (fun t₁ t₂ h₁ h₂ => ?_)
  · rw [rightContractMap_tmul, inner_smul_right, TensorProduct.inner_tmul, mul_comm]
  · simp only [map_add, inner_add_right, h₁, h₂]

private noncomputable def rightContractCLM (u : H) : (H ⊗[ℂ] H) →L[ℂ] H :=
  LinearMap.mkContinuous (rightContractMap u) ‖u‖ fun t => by
    by_cases ht : rightContractMap u t = 0
    · simp [ht]; positivity
    · have hself : ‖rightContractMap u t‖ ^ 2 =
          (inner ℂ (rightContractMap u t) (rightContractMap u t)).re := by
        simp only [inner_self_eq_norm_sq_to_K, RCLike.ofReal_eq_complex_ofReal,
          ← Complex.ofReal_pow, Complex.ofReal_re]
      have hsq : ‖rightContractMap u t‖ ^ 2 ≤ ‖u‖ * ‖rightContractMap u t‖ * ‖t‖ := by
        calc ‖rightContractMap u t‖ ^ 2
            = (inner ℂ (rightContractMap u t ⊗ₜ[ℂ] u) t).re := by
              rw [hself, inner_rightContractMap]
          _ ≤ ‖inner ℂ (rightContractMap u t ⊗ₜ[ℂ] u) t‖ := Complex.re_le_norm _
          _ = ‖inner ℂ (tensorPure (rightContractMap u t) u) (t : Completion (H ⊗[ℂ] H))‖ := by
              rw [tensorPure, Completion.inner_coe]
          _ ≤ ‖tensorPure (rightContractMap u t) u‖ * ‖(t : Completion (H ⊗[ℂ] H))‖ :=
              norm_inner_le_norm _ _
          _ = ‖u‖ * ‖rightContractMap u t‖ * ‖t‖ := by
              rw [norm_tensorPure, Completion.norm_coe]; ring
      have hpos : 0 < ‖rightContractMap u t‖ := norm_pos_iff.mpr ht
      nlinarith

/-- Bell state `(|e₀ e₀⟩ + |e₁ e₁⟩) / √2` in `H ⊗̂ H`. -/
noncomputable def bellState (e₀ e₁ : H) : Completion (H ⊗[ℂ] H) :=
  ((Real.sqrt 2)⁻¹ : ℂ) • (tensorPure e₀ e₀ + tensorPure e₁ e₁)

theorem bellState_norm {e₀ e₁ : H} (he₀ : ‖e₀‖ = 1) (he₁ : ‖e₁‖ = 1)
    (h01 : inner ℂ e₀ e₁ = 0) :
    ‖bellState e₀ e₁‖ = 1 := by
  have h10 : inner ℂ e₁ e₀ = 0 := by rw [← inner_conj_symm, h01, map_zero]
  have h00 : inner ℂ e₀ e₀ = 1 := by simp [inner_self_eq_norm_sq_to_K, he₀]
  have h11 : inner ℂ e₁ e₁ = 1 := by simp [inner_self_eq_norm_sq_to_K, he₁]
  have hsum_sq : ‖tensorPure e₀ e₀ + tensorPure e₁ e₁‖ ^ 2 = 2 := by
    have hi : inner ℂ (tensorPure e₀ e₀ + tensorPure e₁ e₁) (tensorPure e₀ e₀ + tensorPure e₁ e₁) =
        (2 : ℂ) := by
      simp only [inner_add_left, inner_add_right, inner_tensorPure, h00, h11, h01, h10]
      norm_num
    have hre := congrArg Complex.re hi
    simp only [inner_self_eq_norm_sq_to_K, RCLike.ofReal_eq_complex_ofReal,
      ← Complex.ofReal_pow, Complex.ofReal_re] at hre
    simpa using hre
  have hsum_norm : ‖tensorPure e₀ e₀ + tensorPure e₁ e₁‖ = Real.sqrt 2 := by
    rw [← Real.sqrt_sq (norm_nonneg (tensorPure e₀ e₀ + tensorPure e₁ e₁)), hsum_sq]
  rw [bellState, norm_smul, hsum_norm]
  have hpos : (0 : ℝ) < Real.sqrt 2 := Real.sqrt_pos.mpr (by norm_num)
  have hcnorm : ‖((Real.sqrt 2)⁻¹ : ℂ)‖ = (Real.sqrt 2)⁻¹ := by
    rw [← Complex.ofReal_inv, Complex.norm_real, Real.norm_of_nonneg (inv_nonneg.mpr hpos.le)]
  rw [hcnorm, inv_mul_cancel₀ hpos.ne']

variable [CompleteSpace H]

private noncomputable def leftContract (u : H) : Completion (H ⊗[ℂ] H) →L[ℂ] H :=
  (leftContractCLM u).fromCompletion

private lemma leftContract_tensorPure (u x y : H) :
    leftContract u (tensorPure x y) = inner ℂ u x • y := by
  change (leftContractCLM u).fromCompletion ((x ⊗ₜ[ℂ] y : H ⊗[ℂ] H) : Completion (H ⊗[ℂ] H)) = _
  rw [ContinuousLinearMap.fromCompletion_apply_coe]
  rfl

private noncomputable def rightContract (u : H) : Completion (H ⊗[ℂ] H) →L[ℂ] H :=
  (rightContractCLM u).fromCompletion

private lemma rightContract_tensorPure (u x y : H) :
    rightContract u (tensorPure x y) = inner ℂ u y • x := by
  change (rightContractCLM u).fromCompletion ((x ⊗ₜ[ℂ] y : H ⊗[ℂ] H) : Completion (H ⊗[ℂ] H)) = _
  rw [ContinuousLinearMap.fromCompletion_apply_coe]
  rfl

/-- Rank-one operator `|v⟩⟨u| ⊗ I` on `H ⊗̂ H`. -/
private noncomputable def leftKetBra (v u : H) :
    Completion (H ⊗[ℂ] H) →L[ℂ] Completion (H ⊗[ℂ] H) :=
  (leftEmbed v).comp (leftContract u)

/-- Rank-one operator `I ⊗ |v⟩⟨u|` on `H ⊗̂ H`. -/
private noncomputable def rightKetBra (v u : H) :
    Completion (H ⊗[ℂ] H) →L[ℂ] Completion (H ⊗[ℂ] H) :=
  (rightEmbed v).comp (rightContract u)

private lemma leftKetBra_tensorPure (v u x y : H) :
    leftKetBra v u (tensorPure x y) = inner ℂ u x • tensorPure v y := by
  simp only [leftKetBra, ContinuousLinearMap.comp_apply, leftContract_tensorPure,
    leftEmbed_apply, tensorPure_smul_right]

private lemma rightKetBra_tensorPure (v u x y : H) :
    rightKetBra v u (tensorPure x y) = inner ℂ u y • tensorPure x v := by
  simp only [rightKetBra, ContinuousLinearMap.comp_apply, rightContract_tensorPure,
    rightEmbed_apply, tensorPure_smul_left]

omit [CompleteSpace H] in
private lemma clm_eq_on_tensorPure {T₁ T₂ : Completion (H ⊗[ℂ] H) →L[ℂ] Completion (H ⊗[ℂ] H)}
    (h : ∀ x y : H, T₁ (tensorPure x y) = T₂ (tensorPure x y)) : T₁ = T₂ := by
  ext z
  refine Completion.induction_on z (isClosed_eq T₁.continuous T₂.continuous) fun t => ?_
  refine TensorProduct.inductionOn t h fun t₁ t₂ h₁ h₂ => ?_
  simp only [Completion.coe_add, map_add, h₁, h₂]

omit [CompleteSpace H] in
private lemma clm_eq_of_inner_tensorPure
    {T₁ T₂ : Completion (H ⊗[ℂ] H) →L[ℂ] Completion (H ⊗[ℂ] H)}
    (h : ∀ x₁ y₁ x₂ y₂ : H,
      inner ℂ (T₁ (tensorPure x₁ y₁)) (tensorPure x₂ y₂) =
        inner ℂ (T₂ (tensorPure x₁ y₁)) (tensorPure x₂ y₂)) :
    T₁ = T₂ := by
  refine clm_eq_on_tensorPure fun x₁ y₁ => ext_inner_right ℂ fun z => ?_
  refine Completion.induction_on z
    (isClosed_eq (innerSL ℂ (T₁ (tensorPure x₁ y₁))).continuous
      (innerSL ℂ (T₂ (tensorPure x₁ y₁))).continuous) fun t => ?_
  refine TensorProduct.inductionOn t (fun x₂ y₂ => h x₁ y₁ x₂ y₂) fun t₁ t₂ h₁ h₂ => ?_
  simp only [Completion.coe_add, inner_add_right, h₁, h₂]

private lemma leftKetBra_adjoint (v u : H) : (leftKetBra v u).adjoint = leftKetBra u v := by
  refine clm_eq_of_inner_tensorPure fun x₁ y₁ x₂ y₂ => ?_
  rw [ContinuousLinearMap.adjoint_inner_left, leftKetBra_tensorPure, leftKetBra_tensorPure,
    inner_smul_right, inner_smul_left, inner_tensorPure, inner_tensorPure,
    ← inner_conj_symm x₁ v]
  ring

private lemma rightKetBra_adjoint (v u : H) : (rightKetBra v u).adjoint = rightKetBra u v := by
  refine clm_eq_of_inner_tensorPure fun x₁ y₁ x₂ y₂ => ?_
  rw [ContinuousLinearMap.adjoint_inner_left, rightKetBra_tensorPure, rightKetBra_tensorPure,
    inner_smul_right, inner_smul_left, inner_tensorPure, inner_tensorPure,
    ← inner_conj_symm y₁ v]
  ring

private lemma leftKetBra_mul (v₁ u₁ v₂ u₂ : H) :
    leftKetBra v₁ u₁ * leftKetBra v₂ u₂ = inner ℂ u₁ v₂ • leftKetBra v₁ u₂ := by
  refine clm_eq_on_tensorPure fun x y => ?_
  change leftKetBra v₁ u₁ (leftKetBra v₂ u₂ (tensorPure x y)) =
    inner ℂ u₁ v₂ • leftKetBra v₁ u₂ (tensorPure x y)
  simp only [leftKetBra_tensorPure, map_smul, smul_smul]
  ring_nf

private lemma rightKetBra_mul (v₁ u₁ v₂ u₂ : H) :
    rightKetBra v₁ u₁ * rightKetBra v₂ u₂ = inner ℂ u₁ v₂ • rightKetBra v₁ u₂ := by
  refine clm_eq_on_tensorPure fun x y => ?_
  change rightKetBra v₁ u₁ (rightKetBra v₂ u₂ (tensorPure x y)) =
    inner ℂ u₁ v₂ • rightKetBra v₁ u₂ (tensorPure x y)
  simp only [rightKetBra_tensorPure, map_smul, smul_smul]
  ring_nf

private lemma leftKetBra_comm_rightKetBra (v₁ u₁ v₂ u₂ : H) :
    leftKetBra v₁ u₁ * rightKetBra v₂ u₂ = rightKetBra v₂ u₂ * leftKetBra v₁ u₁ := by
  refine clm_eq_on_tensorPure fun x y => ?_
  change leftKetBra v₁ u₁ (rightKetBra v₂ u₂ (tensorPure x y)) =
    rightKetBra v₂ u₂ (leftKetBra v₁ u₁ (tensorPure x y))
  simp only [leftKetBra_tensorPure, rightKetBra_tensorPure, map_smul, smul_smul, mul_comm]

private lemma inv_from_pauli_relations {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℂ E]
    [CompleteSpace E] {Z X P : E →L[ℂ] E}
    (hP2 : P * P = P) (hZ2 : Z * Z = P) (hX2 : X * X = P)
    (hZP : Z * P = Z) (hPZ : P * Z = Z) (hXP : X * P = X) (hPX : P * X = X) :
    (Z + (1 - P)) * (Z + (1 - P)) = 1 ∧ (X + (1 - P)) * (X + (1 - P)) = 1 := by
  refine ⟨?_, ?_⟩
  · calc (Z + (1 - P)) * (Z + (1 - P))
        = Z * Z + (Z - Z * P) + (Z - P * Z) + (1 - P - P + P * P) := by
          simp only [add_mul, mul_add, mul_sub, sub_mul, one_mul, mul_one]; abel
      _ = 1 := by rw [hZ2, hZP, hPZ, hP2]; abel
  · calc (X + (1 - P)) * (X + (1 - P))
        = X * X + (X - X * P) + (X - P * X) + (1 - P - P + P * P) := by
          simp only [add_mul, mul_add, mul_sub, sub_mul, one_mul, mul_one]; abel
      _ = 1 := by rw [hX2, hXP, hPX, hP2]; abel

private lemma rot_inv_from_pauli_relations {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℂ E]
    [CompleteSpace E] {Z X P : E →L[ℂ] E} {c : ℂ} (hc : c * c = (2 : ℂ)⁻¹)
    (hP2 : P * P = P) (hZ2 : Z * Z = P) (hX2 : X * X = P)
    (hZP : Z * P = Z) (hPZ : P * Z = Z) (hXP : X * P = X) (hPX : P * X = X)
    (hZX : Z * X + X * Z = 0) :
    (c • (Z + X) + (1 - P)) * (c • (Z + X) + (1 - P)) = 1 ∧
      (c • (Z - X) + (1 - P)) * (c • (Z - X) + (1 - P)) = 1 := by
  have hQ2 : (1 - P) * (1 - P) = 1 - P := by
    rw [sub_mul, one_mul, mul_sub, mul_one, hP2]; abel
  refine ⟨?_, ?_⟩
  · have hsum2 : (Z + X) * (Z + X) = (2 : ℂ) • P := by
      calc (Z + X) * (Z + X) = Z * Z + (Z * X + X * Z) + X * X := by
            simp only [add_mul, mul_add]; abel
        _ = P + 0 + P := by rw [hZ2, hZX, hX2]
        _ = (2 : ℂ) • P := by rw [add_zero, ← two_smul ℂ P]
    have hc_sum2 : (c • (Z + X)) * (c • (Z + X)) = P := by
      rw [Algebra.mul_smul_comm, Algebra.smul_mul_assoc, hsum2, smul_smul, smul_smul, hc]
      norm_num
    have hR1 : (Z + X) * (1 - P) = 0 := by
      rw [mul_sub, mul_one, add_mul, hZP, hXP, sub_self]
    have hR2 : (1 - P) * (Z + X) = 0 := by
      rw [sub_mul, one_mul, mul_add, hPZ, hPX, sub_self]
    calc (c • (Z + X) + (1 - P)) * (c • (Z + X) + (1 - P))
        = (c • (Z + X)) * (c • (Z + X)) + (c • (Z + X)) * (1 - P) +
            (1 - P) * (c • (Z + X)) + (1 - P) * (1 - P) := by
          rw [add_mul, mul_add, mul_add]; abel
      _ = P + c • ((Z + X) * (1 - P)) + c • ((1 - P) * (Z + X)) + (1 - P) := by
          rw [hc_sum2, Algebra.smul_mul_assoc, Algebra.mul_smul_comm, hQ2]
      _ = P + 0 + 0 + (1 - P) := by rw [hR1, hR2, smul_zero]
      _ = 1 := by abel
  · have hdiff2 : (Z - X) * (Z - X) = (2 : ℂ) • P := by
      calc (Z - X) * (Z - X) = Z * Z - (Z * X + X * Z) + X * X := by
            simp only [sub_mul, mul_sub]; abel
        _ = P - 0 + P := by rw [hZ2, hZX, hX2]
        _ = (2 : ℂ) • P := by rw [sub_zero, ← two_smul ℂ P]
    have hc_diff2 : (c • (Z - X)) * (c • (Z - X)) = P := by
      rw [Algebra.mul_smul_comm, Algebra.smul_mul_assoc, hdiff2, smul_smul, smul_smul, hc]
      norm_num
    have hR1 : (Z - X) * (1 - P) = 0 := by
      rw [mul_sub, mul_one, sub_mul, hZP, hXP, sub_self]
    have hR2 : (1 - P) * (Z - X) = 0 := by
      rw [sub_mul, one_mul, mul_sub, hPZ, hPX, sub_self]
    calc (c • (Z - X) + (1 - P)) * (c • (Z - X) + (1 - P))
        = (c • (Z - X)) * (c • (Z - X)) + (c • (Z - X)) * (1 - P) +
            (1 - P) * (c • (Z - X)) + (1 - P) * (1 - P) := by
          rw [add_mul, mul_add, mul_add]; abel
      _ = P + c • ((Z - X) * (1 - P)) + c • ((1 - P) * (Z - X)) + (1 - P) := by
          rw [hc_diff2, Algebra.smul_mul_assoc, Algebra.mul_smul_comm, hQ2]
      _ = P + 0 + 0 + (1 - P) := by rw [hR1, hR2, smul_zero]
      _ = 1 := by abel

omit [CompleteSpace H] in
private lemma pauli_relations_of_ketBra {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℂ E]
    [CompleteSpace E] (kb : H → H → (E →L[ℂ] E))
    (hkb : ∀ v₁ u₁ v₂ u₂ : H, kb v₁ u₁ * kb v₂ u₂ = inner ℂ u₁ v₂ • kb v₁ u₂)
    {e₀ e₁ : H} (h00 : inner ℂ e₀ e₀ = 1) (h11 : inner ℂ e₁ e₁ = 1)
    (h01 : inner ℂ e₀ e₁ = 0) (h10 : inner ℂ e₁ e₀ = 0) :
    let P := kb e₀ e₀ + kb e₁ e₁
    let Z := kb e₀ e₀ - kb e₁ e₁
    let X := kb e₀ e₁ + kb e₁ e₀
    P * P = P ∧ Z * Z = P ∧ X * X = P ∧
      Z * P = Z ∧ P * Z = Z ∧ X * P = X ∧ P * X = X ∧ Z * X + X * Z = 0 := by
  intro P Z X
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · dsimp [P]
    rw [add_mul, mul_add, mul_add, hkb, hkb, hkb, hkb, h00, h01, h10, h11]
    simp only [one_smul, zero_smul, add_zero, zero_add]
  · dsimp [Z, P]
    rw [sub_mul, mul_sub, mul_sub, hkb, hkb, hkb, hkb, h00, h01, h10, h11]
    simp only [one_smul, zero_smul, sub_zero, zero_sub, sub_neg_eq_add]
  · dsimp [X, P]
    rw [add_mul, mul_add, mul_add, hkb, hkb, hkb, hkb, h00, h01, h10, h11]
    simp only [one_smul, zero_smul, add_zero, add_comm]
  · dsimp [Z, P]
    rw [sub_mul, mul_add, mul_add, hkb, hkb, hkb, hkb, h00, h01, h10, h11]
    simp only [one_smul, zero_smul, add_zero, zero_add]
  · dsimp [Z, P]
    rw [add_mul, mul_sub, mul_sub, hkb, hkb, hkb, hkb, h00, h01, h10, h11]
    simp only [one_smul, zero_smul, sub_zero, zero_sub]
    abel
  · dsimp [X, P]
    rw [add_mul, mul_add, mul_add, hkb, hkb, hkb, hkb, h00, h01, h10, h11]
    simp only [one_smul, zero_smul, add_zero, add_comm]
  · dsimp [X, P]
    rw [add_mul, mul_add, mul_add, hkb, hkb, hkb, hkb, h00, h01, h10, h11]
    simp only [one_smul, zero_smul, add_zero, zero_add]
  · dsimp [Z, X]
    rw [sub_mul, mul_add, mul_add, add_mul, mul_sub, mul_sub,
      hkb, hkb, hkb, hkb, hkb, hkb, hkb, hkb, h00, h01, h10, h11]
    simp only [one_smul, zero_smul, add_zero, zero_add, sub_zero, zero_sub]
    abel

private lemma pauli_left_action {e₀ e₁ y : H}
    (h00 : inner ℂ e₀ e₀ = 1) (h11 : inner ℂ e₁ e₁ = 1)
    (h01 : inner ℂ e₀ e₁ = 0) (h10 : inner ℂ e₁ e₀ = 0) :
    let P := leftKetBra e₀ e₀ + leftKetBra e₁ e₁
    let Q := (1 : Completion (H ⊗[ℂ] H) →L[ℂ] Completion (H ⊗[ℂ] H)) - P
    let Z := leftKetBra e₀ e₀ - leftKetBra e₁ e₁
    let X := leftKetBra e₀ e₁ + leftKetBra e₁ e₀
    (Z + Q) (tensorPure e₀ y) = tensorPure e₀ y ∧
      (Z + Q) (tensorPure e₁ y) = -tensorPure e₁ y ∧
      (X + Q) (tensorPure e₀ y) = tensorPure e₁ y ∧
      (X + Q) (tensorPure e₁ y) = tensorPure e₀ y := by
  intro P Q Z X
  have h1_0 : (1 : Completion (H ⊗[ℂ] H) →L[ℂ] Completion (H ⊗[ℂ] H)) (tensorPure e₀ y) =
      tensorPure e₀ y := rfl
  have h1_1 : (1 : Completion (H ⊗[ℂ] H) →L[ℂ] Completion (H ⊗[ℂ] H)) (tensorPure e₁ y) =
      tensorPure e₁ y := rfl
  refine ⟨?_, ?_, ?_, ?_⟩
  · dsimp [Z, Q, P]
    rw [add_apply, sub_apply, sub_apply, add_apply, h1_0]
    simp only [leftKetBra_tensorPure, h00, h10, one_smul, zero_smul]
    abel
  · dsimp [Z, Q, P]
    rw [add_apply, sub_apply, sub_apply, add_apply, h1_1]
    simp only [leftKetBra_tensorPure, h01, h11, one_smul, zero_smul]
    abel
  · dsimp [X, Q, P]
    rw [add_apply, add_apply, sub_apply, add_apply, h1_0]
    simp only [leftKetBra_tensorPure, h00, h10, one_smul, zero_smul]
    abel
  · dsimp [X, Q, P]
    rw [add_apply, add_apply, sub_apply, add_apply, h1_1]
    simp only [leftKetBra_tensorPure, h01, h11, one_smul, zero_smul]
    abel

private lemma pauli_right_action {e₀ e₁ x : H} {c : ℂ}
    (h00 : inner ℂ e₀ e₀ = 1) (h11 : inner ℂ e₁ e₁ = 1)
    (h01 : inner ℂ e₀ e₁ = 0) (h10 : inner ℂ e₁ e₀ = 0) :
    let P := rightKetBra e₀ e₀ + rightKetBra e₁ e₁
    let Q := (1 : Completion (H ⊗[ℂ] H) →L[ℂ] Completion (H ⊗[ℂ] H)) - P
    let Z := rightKetBra e₀ e₀ - rightKetBra e₁ e₁
    let X := rightKetBra e₀ e₁ + rightKetBra e₁ e₀
    (c • (Z + X) + Q) (tensorPure x e₀) = c • (tensorPure x e₀ + tensorPure x e₁) ∧
      (c • (Z + X) + Q) (tensorPure x e₁) = c • (-tensorPure x e₁ + tensorPure x e₀) ∧
      (c • (Z - X) + Q) (tensorPure x e₀) = c • (tensorPure x e₀ - tensorPure x e₁) ∧
      (c • (Z - X) + Q) (tensorPure x e₁) = c • (-tensorPure x e₁ - tensorPure x e₀) := by
  intro P Q Z X
  have h1_0 : (1 : Completion (H ⊗[ℂ] H) →L[ℂ] Completion (H ⊗[ℂ] H)) (tensorPure x e₀) =
      tensorPure x e₀ := rfl
  have h1_1 : (1 : Completion (H ⊗[ℂ] H) →L[ℂ] Completion (H ⊗[ℂ] H)) (tensorPure x e₁) =
      tensorPure x e₁ := rfl
  refine ⟨?_, ?_, ?_, ?_⟩
  · dsimp [Z, X, Q, P]
    rw [add_apply, smul_apply, add_apply, sub_apply, add_apply, sub_apply, add_apply, h1_0]
    simp only [rightKetBra_tensorPure, h00, h10, one_smul, zero_smul]
    rw [smul_add, smul_add, smul_sub, smul_add, smul_zero]
    abel
  · dsimp [Z, X, Q, P]
    rw [add_apply, smul_apply, add_apply, sub_apply, add_apply, sub_apply, add_apply, h1_1]
    simp only [rightKetBra_tensorPure, h01, h11, one_smul, zero_smul]
    rw [smul_add, smul_sub, smul_add, smul_add, smul_neg, smul_zero]
    abel
  · dsimp [Z, X, Q, P]
    rw [add_apply, smul_apply, sub_apply, sub_apply, add_apply, sub_apply, add_apply, h1_0]
    simp only [rightKetBra_tensorPure, h00, h10, one_smul, zero_smul]
    rw [smul_sub, smul_sub, smul_add, smul_sub, smul_zero]
    abel
  · dsimp [Z, X, Q, P]
    rw [add_apply, smul_apply, sub_apply, sub_apply, add_apply, sub_apply, add_apply, h1_1]
    simp only [rightKetBra_tensorPure, h01, h11, one_smul, zero_smul]
    rw [smul_sub, smul_sub, smul_add, smul_sub, smul_neg, smul_zero]
    abel

private lemma chshOp_bell_eigen {V : Type*} [NormedAddCommGroup V] [InnerProductSpace ℂ V]
    [CompleteSpace V] {A₀ A₁ B₀ B₁ : V →L[ℂ] V} {v₀₀ v₀₁ v₁₀ v₁₁ : V} {c : ℂ}
    (hc4 : (4 : ℂ) * c = (2 * Real.sqrt 2 : ℂ))
    (hA₀_00 : A₀ v₀₀ = v₀₀) (hA₀_01 : A₀ v₀₁ = v₀₁)
    (hA₀_10 : A₀ v₁₀ = -v₁₀) (hA₀_11 : A₀ v₁₁ = -v₁₁)
    (hA₁_00 : A₁ v₀₀ = v₁₀) (hA₁_01 : A₁ v₀₁ = v₁₁)
    (hA₁_10 : A₁ v₁₀ = v₀₀) (hA₁_11 : A₁ v₁₁ = v₀₁)
    (hB₀_00 : B₀ v₀₀ = c • (v₀₀ + v₀₁)) (hB₀_11 : B₀ v₁₁ = c • (-v₁₁ + v₁₀))
    (hB₁_00 : B₁ v₀₀ = c • (v₀₀ - v₀₁)) (hB₁_11 : B₁ v₁₁ = c • (-v₁₁ - v₁₀)) :
    chshOp A₀ A₁ B₀ B₁ (c • (v₀₀ + v₁₁)) = (2 * Real.sqrt 2 : ℂ) • (c • (v₀₀ + v₁₁)) := by
  have hS_00 : chshOp A₀ A₁ B₀ B₁ v₀₀ = (2 * c) • (v₀₀ + v₁₁) := by
    unfold chshOp
    rw [sub_apply, add_apply, add_apply]
    change A₀ (B₀ v₀₀) + A₀ (B₁ v₀₀) + A₁ (B₀ v₀₀) - A₁ (B₁ v₀₀) = _
    rw [hB₀_00, hB₁_00, map_smul, map_smul, map_smul, map_smul,
      map_add, map_sub, map_add, map_sub, hA₀_00, hA₀_01, hA₁_00, hA₁_01]
    module
  have hS_11 : chshOp A₀ A₁ B₀ B₁ v₁₁ = (2 * c) • (v₀₀ + v₁₁) := by
    unfold chshOp
    rw [sub_apply, add_apply, add_apply]
    change A₀ (B₀ v₁₁) + A₀ (B₁ v₁₁) + A₁ (B₀ v₁₁) - A₁ (B₁ v₁₁) = _
    rw [hB₀_11, hB₁_11, map_smul, map_smul, map_smul, map_smul,
      map_add, map_sub, map_neg, map_add, map_sub, map_neg,
      hA₀_11, hA₀_10, hA₁_11, hA₁_10]
    module
  calc chshOp A₀ A₁ B₀ B₁ (c • (v₀₀ + v₁₁))
      = c • (chshOp A₀ A₁ B₀ B₁ v₀₀ + chshOp A₀ A₁ B₀ B₁ v₁₁) := by rw [map_smul, map_add]
    _ = c • ((2 * c) • (v₀₀ + v₁₁) + (2 * c) • (v₀₀ + v₁₁)) := by rw [hS_00, hS_11]
    _ = (4 * c) • (c • (v₀₀ + v₁₁)) := by module
    _ = (2 * Real.sqrt 2 : ℂ) • (c • (v₀₀ + v₁₁)) := by rw [hc4]

private noncomputable def bellP_L (e₀ e₁ : H) :
    Completion (H ⊗[ℂ] H) →L[ℂ] Completion (H ⊗[ℂ] H) :=
  leftKetBra e₀ e₀ + leftKetBra e₁ e₁

private noncomputable def bellA₀ (e₀ e₁ : H) :
    Completion (H ⊗[ℂ] H) →L[ℂ] Completion (H ⊗[ℂ] H) :=
  (leftKetBra e₀ e₀ - leftKetBra e₁ e₁) + (1 - bellP_L e₀ e₁)

private noncomputable def bellA₁ (e₀ e₁ : H) :
    Completion (H ⊗[ℂ] H) →L[ℂ] Completion (H ⊗[ℂ] H) :=
  (leftKetBra e₀ e₁ + leftKetBra e₁ e₀) + (1 - bellP_L e₀ e₁)

private noncomputable def bellP_R (e₀ e₁ : H) :
    Completion (H ⊗[ℂ] H) →L[ℂ] Completion (H ⊗[ℂ] H) :=
  rightKetBra e₀ e₀ + rightKetBra e₁ e₁

private noncomputable def bellB₀ (e₀ e₁ : H) :
    Completion (H ⊗[ℂ] H) →L[ℂ] Completion (H ⊗[ℂ] H) :=
  ((Real.sqrt 2)⁻¹ : ℂ) • ((rightKetBra e₀ e₀ - rightKetBra e₁ e₁) +
    (rightKetBra e₀ e₁ + rightKetBra e₁ e₀)) + (1 - bellP_R e₀ e₁)

private noncomputable def bellB₁ (e₀ e₁ : H) :
    Completion (H ⊗[ℂ] H) →L[ℂ] Completion (H ⊗[ℂ] H) :=
  ((Real.sqrt 2)⁻¹ : ℂ) • ((rightKetBra e₀ e₀ - rightKetBra e₁ e₁) -
    (rightKetBra e₀ e₁ + rightKetBra e₁ e₀)) + (1 - bellP_R e₀ e₁)

private lemma bellOps_isSelfAdjoint (e₀ e₁ : H) :
    IsSelfAdjoint (bellA₀ e₀ e₁) ∧ IsSelfAdjoint (bellA₁ e₀ e₁) ∧
      IsSelfAdjoint (bellB₀ e₀ e₁) ∧ IsSelfAdjoint (bellB₁ e₀ e₁) := by
  have hadj1 : ContinuousLinearMap.adjoint
      (1 : Completion (H ⊗[ℂ] H) →L[ℂ] Completion (H ⊗[ℂ] H)) = 1 :=
    ContinuousLinearMap.adjoint_id
  have hc_conj : (starRingEnd ℂ) ((Real.sqrt 2)⁻¹ : ℂ) = ((Real.sqrt 2)⁻¹ : ℂ) := by
    rw [← Complex.ofReal_inv, Complex.conj_ofReal]
  have hPL : ContinuousLinearMap.adjoint (bellP_L e₀ e₁) = bellP_L e₀ e₁ := by
    rw [bellP_L, map_add, leftKetBra_adjoint, leftKetBra_adjoint]
  have hQL : ContinuousLinearMap.adjoint (1 - bellP_L e₀ e₁) = 1 - bellP_L e₀ e₁ := by
    rw [map_sub, hadj1, hPL]
  have hPR : ContinuousLinearMap.adjoint (bellP_R e₀ e₁) = bellP_R e₀ e₁ := by
    rw [bellP_R, map_add, rightKetBra_adjoint, rightKetBra_adjoint]
  have hQR : ContinuousLinearMap.adjoint (1 - bellP_R e₀ e₁) = 1 - bellP_R e₀ e₁ := by
    rw [map_sub, hadj1, hPR]
  have hZR : ContinuousLinearMap.adjoint (rightKetBra e₀ e₀ - rightKetBra e₁ e₁) =
      rightKetBra e₀ e₀ - rightKetBra e₁ e₁ := by
    rw [map_sub, rightKetBra_adjoint, rightKetBra_adjoint]
  have hXR : ContinuousLinearMap.adjoint (rightKetBra e₀ e₁ + rightKetBra e₁ e₀) =
      rightKetBra e₀ e₁ + rightKetBra e₁ e₀ := by
    rw [map_add, rightKetBra_adjoint, rightKetBra_adjoint, add_comm]
  refine ⟨?_, ?_, ?_, ?_⟩
  · rw [ContinuousLinearMap.isSelfAdjoint_iff', bellA₀, map_add, map_sub,
      leftKetBra_adjoint, leftKetBra_adjoint, hQL]
  · rw [ContinuousLinearMap.isSelfAdjoint_iff', bellA₁, map_add, map_add,
      leftKetBra_adjoint, leftKetBra_adjoint, add_comm (leftKetBra e₁ e₀), hQL]
  · rw [ContinuousLinearMap.isSelfAdjoint_iff', bellB₀, map_add, map_smulₛₗ, map_add,
      hc_conj, hZR, hXR, hQR]
  · rw [ContinuousLinearMap.isSelfAdjoint_iff', bellB₁, map_add, map_smulₛₗ, map_sub,
      hc_conj, hZR, hXR, hQR]

private lemma bellOps_sq_eq_one {e₀ e₁ : H}
    (h00 : inner ℂ e₀ e₀ = 1) (h11 : inner ℂ e₁ e₁ = 1)
    (h01 : inner ℂ e₀ e₁ = 0) (h10 : inner ℂ e₁ e₀ = 0) :
    bellA₀ e₀ e₁ * bellA₀ e₀ e₁ = 1 ∧ bellA₁ e₀ e₁ * bellA₁ e₀ e₁ = 1 ∧
      bellB₀ e₀ e₁ * bellB₀ e₀ e₁ = 1 ∧ bellB₁ e₀ e₁ * bellB₁ e₀ e₁ = 1 := by
  have hc_sq : ((Real.sqrt 2)⁻¹ : ℂ) * ((Real.sqrt 2)⁻¹ : ℂ) = (2 : ℂ)⁻¹ := by
    have h2 : (Real.sqrt 2 : ℂ) * (Real.sqrt 2 : ℂ) = 2 := by
      exact_mod_cast Real.mul_self_sqrt (by norm_num : (0 : ℝ) ≤ 2)
    rw [← mul_inv, h2]
  obtain ⟨hPL2, hZL2, hXL2, hZLP, hPZL, hXLP, hPXL, _⟩ :=
    pauli_relations_of_ketBra leftKetBra leftKetBra_mul h00 h11 h01 h10
  obtain ⟨hPR2, hZR2, hXR2, hZRP, hPZR, hXRP, hPXR, hZXR⟩ :=
    pauli_relations_of_ketBra rightKetBra rightKetBra_mul h00 h11 h01 h10
  obtain ⟨hA₀, hA₁⟩ := inv_from_pauli_relations hPL2 hZL2 hXL2 hZLP hPZL hXLP hPXL
  obtain ⟨hB₀, hB₁⟩ :=
    rot_inv_from_pauli_relations hc_sq hPR2 hZR2 hXR2 hZRP hPZR hXRP hPXR hZXR
  exact ⟨hA₀, hA₁, hB₀, hB₁⟩

private lemma bellOps_commute (e₀ e₁ : H) :
    bellA₀ e₀ e₁ * bellB₀ e₀ e₁ = bellB₀ e₀ e₁ * bellA₀ e₀ e₁ ∧
      bellA₀ e₀ e₁ * bellB₁ e₀ e₁ = bellB₁ e₀ e₁ * bellA₀ e₀ e₁ ∧
      bellA₁ e₀ e₁ * bellB₀ e₀ e₁ = bellB₀ e₀ e₁ * bellA₁ e₀ e₁ ∧
      bellA₁ e₀ e₁ * bellB₁ e₀ e₁ = bellB₁ e₀ e₁ * bellA₁ e₀ e₁ := by
  have hcomm_gen : ∀ v₁ u₁ v₂ u₂ : H, Commute (leftKetBra v₁ u₁) (rightKetBra v₂ u₂) :=
    leftKetBra_comm_rightKetBra
  have hcomm_PL : ∀ v u, Commute (bellP_L e₀ e₁) (rightKetBra v u) := fun v u =>
    (hcomm_gen e₀ e₀ v u).add_left (hcomm_gen e₁ e₁ v u)
  have hcomm_A₀_R : ∀ v u, Commute (bellA₀ e₀ e₁) (rightKetBra v u) := fun v u =>
    ((hcomm_gen e₀ e₀ v u).sub_left (hcomm_gen e₁ e₁ v u)).add_left
      ((Commute.one_left _).sub_left (hcomm_PL v u))
  have hcomm_A₁_R : ∀ v u, Commute (bellA₁ e₀ e₁) (rightKetBra v u) := fun v u =>
    ((hcomm_gen e₀ e₁ v u).add_left (hcomm_gen e₁ e₀ v u)).add_left
      ((Commute.one_left _).sub_left (hcomm_PL v u))
  have hA₀_PR : Commute (bellA₀ e₀ e₁) (bellP_R e₀ e₁) :=
    (hcomm_A₀_R e₀ e₀).add_right (hcomm_A₀_R e₁ e₁)
  have hA₀_ZR : Commute (bellA₀ e₀ e₁) (rightKetBra e₀ e₀ - rightKetBra e₁ e₁) :=
    (hcomm_A₀_R e₀ e₀).sub_right (hcomm_A₀_R e₁ e₁)
  have hA₀_XR : Commute (bellA₀ e₀ e₁) (rightKetBra e₀ e₁ + rightKetBra e₁ e₀) :=
    (hcomm_A₀_R e₀ e₁).add_right (hcomm_A₀_R e₁ e₀)
  have hA₁_PR : Commute (bellA₁ e₀ e₁) (bellP_R e₀ e₁) :=
    (hcomm_A₁_R e₀ e₀).add_right (hcomm_A₁_R e₁ e₁)
  have hA₁_ZR : Commute (bellA₁ e₀ e₁) (rightKetBra e₀ e₀ - rightKetBra e₁ e₁) :=
    (hcomm_A₁_R e₀ e₀).sub_right (hcomm_A₁_R e₁ e₁)
  have hA₁_XR : Commute (bellA₁ e₀ e₁) (rightKetBra e₀ e₁ + rightKetBra e₁ e₀) :=
    (hcomm_A₁_R e₀ e₁).add_right (hcomm_A₁_R e₁ e₀)
  exact ⟨((hA₀_ZR.add_right hA₀_XR).smul_right _).add_right ((Commute.one_right _).sub_right hA₀_PR),
    ((hA₀_ZR.sub_right hA₀_XR).smul_right _).add_right ((Commute.one_right _).sub_right hA₀_PR),
    ((hA₁_ZR.add_right hA₁_XR).smul_right _).add_right ((Commute.one_right _).sub_right hA₁_PR),
    ((hA₁_ZR.sub_right hA₁_XR).smul_right _).add_right ((Commute.one_right _).sub_right hA₁_PR)⟩

/-- Explicit `2 * √2` quantum CHSH violation: for ANY complete complex Hilbert space `H`
and any two orthonormal vectors `e₀, e₁ : H`, there exist self-adjoint involutions
`A₀, A₁, B₀, B₁ : Completion (H ⊗[ℂ] H) →L[ℂ] Completion (H ⊗[ℂ] H)` with
`Aᵢ * Bⱼ = Bⱼ * Aᵢ` such that the Bell state `Ψ = (√2)⁻¹ • (|e₀ e₀⟩ + |e₁ e₁⟩)`
is a unit vector achieving `Re ⟨Ψ, chshOp A₀ A₁ B₀ B₁ Ψ⟩ = 2 * √2 > 2`. -/
theorem chsh_violation_of_two_orthonormal {e₀ e₁ : H}
    (he₀ : ‖e₀‖ = 1) (he₁ : ‖e₁‖ = 1) (h01 : inner ℂ e₀ e₁ = 0) :
    ∃ A₀ A₁ B₀ B₁ : Completion (H ⊗[ℂ] H) →L[ℂ] Completion (H ⊗[ℂ] H),
      IsSelfAdjoint A₀ ∧ IsSelfAdjoint A₁ ∧ IsSelfAdjoint B₀ ∧ IsSelfAdjoint B₁ ∧
      A₀ * A₀ = 1 ∧ A₁ * A₁ = 1 ∧ B₀ * B₀ = 1 ∧ B₁ * B₁ = 1 ∧
      A₀ * B₀ = B₀ * A₀ ∧ A₀ * B₁ = B₁ * A₀ ∧ A₁ * B₀ = B₀ * A₁ ∧ A₁ * B₁ = B₁ * A₁ ∧
      let Ψ : Completion (H ⊗[ℂ] H) :=
        ((Real.sqrt 2)⁻¹ : ℂ) • (tensorPure e₀ e₀ + tensorPure e₁ e₁)
      ‖Ψ‖ = 1 ∧
      (inner ℂ Ψ (chshOp A₀ A₁ B₀ B₁ Ψ)).re = 2 * Real.sqrt 2 ∧
      2 < (inner ℂ Ψ (chshOp A₀ A₁ B₀ B₁ Ψ)).re := by
  have h10 : inner ℂ e₁ e₀ = 0 := by rw [← inner_conj_symm, h01, map_zero]
  have h00 : inner ℂ e₀ e₀ = 1 := by simp [inner_self_eq_norm_sq_to_K, he₀]
  have h11 : inner ℂ e₁ e₁ = 1 := by simp [inner_self_eq_norm_sq_to_K, he₁]
  obtain ⟨hA₀_sa, hA₁_sa, hB₀_sa, hB₁_sa⟩ := bellOps_isSelfAdjoint e₀ e₁
  obtain ⟨hA₀_sq, hA₁_sq, hB₀_sq, hB₁_sq⟩ := bellOps_sq_eq_one h00 h11 h01 h10
  obtain ⟨hAB₀₀, hAB₀₁, hAB₁₀, hAB₁₁⟩ := bellOps_commute e₀ e₁
  refine ⟨bellA₀ e₀ e₁, bellA₁ e₀ e₁, bellB₀ e₀ e₁, bellB₁ e₀ e₁,
    hA₀_sa, hA₁_sa, hB₀_sa, hB₁_sa, hA₀_sq, hA₁_sq, hB₀_sq, hB₁_sq,
    hAB₀₀, hAB₀₁, hAB₁₀, hAB₁₁, ?_⟩
  let Ψ : Completion (H ⊗[ℂ] H) := ((Real.sqrt 2)⁻¹ : ℂ) • (tensorPure e₀ e₀ + tensorPure e₁ e₁)
  have hΨ_norm : ‖Ψ‖ = 1 := bellState_norm he₀ he₁ h01
  obtain ⟨hA₀_00, hA₀_10, hA₁_00, hA₁_10⟩ := pauli_left_action (y := e₀) h00 h11 h01 h10
  obtain ⟨hA₀_01, hA₀_11, hA₁_01, hA₁_11⟩ := pauli_left_action (y := e₁) h00 h11 h01 h10
  obtain ⟨hB₀_00, _, hB₁_00, _⟩ :=
    pauli_right_action (x := e₀) (c := ((Real.sqrt 2)⁻¹ : ℂ)) h00 h11 h01 h10
  obtain ⟨_, hB₀_11, _, hB₁_11⟩ :=
    pauli_right_action (x := e₁) (c := ((Real.sqrt 2)⁻¹ : ℂ)) h00 h11 h01 h10
  have h4c : (4 : ℂ) * ((Real.sqrt 2)⁻¹ : ℂ) = (2 * Real.sqrt 2 : ℂ) := by
    have hsq : (Real.sqrt 2 : ℂ) ≠ 0 := by exact_mod_cast (Real.sqrt_pos.mpr (by norm_num)).ne'
    have h2 : (Real.sqrt 2 : ℂ) ^ 2 = 2 := by
      exact_mod_cast Real.sq_sqrt (by norm_num : (0 : ℝ) ≤ 2)
    rw [← div_eq_mul_inv, div_eq_iff hsq]
    calc (4 : ℂ) = 2 * 2 := by norm_num
      _ = 2 * (Real.sqrt 2 : ℂ) ^ 2 := by rw [h2]
      _ = 2 * Real.sqrt 2 * Real.sqrt 2 := by ring
  have hS_Ψ : chshOp (bellA₀ e₀ e₁) (bellA₁ e₀ e₁) (bellB₀ e₀ e₁) (bellB₁ e₀ e₁) Ψ =
      (2 * Real.sqrt 2 : ℂ) • Ψ :=
    chshOp_bell_eigen h4c hA₀_00 hA₀_01 hA₀_10 hA₀_11 hA₁_00 hA₁_01 hA₁_10 hA₁_11
      hB₀_00 hB₀_11 hB₁_00 hB₁_11
  have hexp :
      (inner ℂ Ψ (chshOp (bellA₀ e₀ e₁) (bellA₁ e₀ e₁) (bellB₀ e₀ e₁) (bellB₁ e₀ e₁) Ψ)).re =
        2 * Real.sqrt 2 := by
    rw [hS_Ψ, inner_smul_right]
    have hΨΨ : inner ℂ Ψ Ψ = (1 : ℂ) := by
      rw [inner_self_eq_norm_sq_to_K, hΨ_norm]
      simp
    rw [hΨΨ, mul_one]
    norm_cast
  have hgt : 2 <
      (inner ℂ Ψ (chshOp (bellA₀ e₀ e₁) (bellA₁ e₀ e₁) (bellB₀ e₀ e₁) (bellB₁ e₀ e₁) Ψ)).re := by
    rw [hexp]
    have h1lt : (1 : ℝ) < Real.sqrt 2 := by
      rw [← Real.sqrt_one]
      exact Real.sqrt_lt_sqrt (by norm_num) (by norm_num)
    linarith
  exact ⟨hΨ_norm, hexp, hgt⟩

end BellViolation

end DotProduct.QuantumInfo
