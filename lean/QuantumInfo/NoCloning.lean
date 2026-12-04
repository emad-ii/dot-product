import QuantumInfo.Basic

/-!
# No-Cloning and No-Deleting Theorems

Formalization of the quantum no-cloning theorem (for linear isometries, unitaries, and
up to arbitrary unit phase factors on rays) and the quantum no-deleting theorem in
`DotProduct.QuantumInfo`.
-/

namespace DotProduct.QuantumInfo

open scoped InnerProductSpace TensorProduct

private lemma inner_self_eq_one_of_norm_eq_one {E : Type*}
    [NormedAddCommGroup E] [InnerProductSpace ℂ E] {x : E} (hx : ‖x‖ = 1) :
    inner ℂ x x = 1 := by
  rw [inner_self_eq_norm_sq_to_K, hx]
  simp

private lemma eq_of_norm_one_inner_eq_one {E : Type*}
    [NormedAddCommGroup E] [InnerProductSpace ℂ E] {x y : E}
    (hx : ‖x‖ = 1) (hy : ‖y‖ = 1) (hxy : inner ℂ x y = 1) : x = y := by
  have hsq : ‖x - y‖ ^ 2 = 0 := by
    rw [norm_sub_sq (𝕜 := ℂ) x y, hx, hy, hxy]
    norm_num
  exact sub_eq_zero.mp (norm_eq_zero.mp (sq_eq_zero_iff.mp hsq))

private lemma linearIsometry_inner_map {E : Type*}
    [NormedAddCommGroup E] [InnerProductSpace ℂ E]
    (U : UniformSpace.Completion E →ₗᵢ[ℂ] UniformSpace.Completion E)
    (x y : UniformSpace.Completion E) :
    inner ℂ (U x) (U y) = inner ℂ x y := by
  have hre : (inner ℂ (U x) (U y)).re = (inner ℂ x y).re := by
    have h1 := norm_add_sq (𝕜 := ℂ) (U x) (U y)
    have h2 := norm_sub_sq (𝕜 := ℂ) (U x) (U y)
    have h3 := norm_add_sq (𝕜 := ℂ) x y
    have h4 := norm_sub_sq (𝕜 := ℂ) x y
    rw [← U.map_add, U.norm_map] at h1
    rw [← U.map_sub, U.norm_map] at h2
    rw [U.norm_map, U.norm_map] at h1 h2
    simp only [RCLike.re_to_complex] at h1 h2 h3 h4
    linarith
  have him : (inner ℂ (U x) (U y)).im = (inner ℂ x y).im := by
    have h1 := norm_add_sq (𝕜 := ℂ) (U x) (Complex.I • U y)
    have h2 := norm_sub_sq (𝕜 := ℂ) (U x) (Complex.I • U y)
    have h3 := norm_add_sq (𝕜 := ℂ) x (Complex.I • y)
    have h4 := norm_sub_sq (𝕜 := ℂ) x (Complex.I • y)
    have hadd : ‖U x + Complex.I • U y‖ = ‖x + Complex.I • y‖ := by
      rw [← U.map_smul Complex.I y, ← U.map_add, U.norm_map]
    have hsub : ‖U x - Complex.I • U y‖ = ‖x - Complex.I • y‖ := by
      rw [← U.map_smul Complex.I y, ← U.map_sub, U.norm_map]
    rw [hadd, U.norm_map] at h1
    rw [hsub, U.norm_map] at h2
    simp only [inner_smul_right, norm_smul, Complex.norm_I, one_mul,
      RCLike.re_to_complex, Complex.mul_re, Complex.I_re, Complex.I_im, zero_mul,
      zero_sub] at h1 h2 h3 h4
    linarith
  exact Complex.ext hre him

section NoCloning

/-- **No-Cloning Overlap Theorem**: If a linear isometry `U` on `H ⊗̂ H` clones two unit states
`ψ` and `φ` using a fixed blank state `χ` (`‖χ‖ = 1`), then `⟨ψ, φ⟩ = 0 ∨ ⟨ψ, φ⟩ = 1`. -/
theorem no_cloning_overlap {H : Type*} [NormedAddCommGroup H] [InnerProductSpace ℂ H]
    (U : UniformSpace.Completion (H ⊗[ℂ] H) →ₗᵢ[ℂ] UniformSpace.Completion (H ⊗[ℂ] H))
    {ψ φ χ : H} (_hψ : ‖ψ‖ = 1) (_hφ : ‖φ‖ = 1) (hχ : ‖χ‖ = 1)
    (hUψ : U (tensorPure ψ χ) = tensorPure ψ ψ)
    (hUφ : U (tensorPure φ χ) = tensorPure φ φ) :
    inner ℂ ψ φ = 0 ∨ inner ℂ ψ φ = 1 := by
  have h := U.inner_map_map (tensorPure ψ χ) (tensorPure φ χ)
  rw [hUψ, hUφ, inner_tensorPure, inner_tensorPure, inner_self_eq_one_of_norm_eq_one hχ,
    mul_one] at h
  have hmul : inner ℂ ψ φ * (inner ℂ ψ φ - 1) = 0 := by linear_combination h
  rcases mul_eq_zero.mp hmul with h0 | h1
  · exact Or.inl h0
  · exact Or.inr (sub_eq_zero.mp h1)

/-- **No-Cloning Theorem (Isometry)**: Non-orthogonal distinct unit states `ψ ≠ φ` with
`⟨ψ, φ⟩ ≠ 0` cannot be cloned by any linear isometry on `H ⊗̂ H`. -/
theorem no_cloning_isometry {H : Type*} [NormedAddCommGroup H] [InnerProductSpace ℂ H]
    {ψ φ : H} (hψ : ‖ψ‖ = 1) (hφ : ‖φ‖ = 1)
    (hinner : inner ℂ ψ φ ≠ 0) (hne : ψ ≠ φ) :
    ¬ ∃ (U : UniformSpace.Completion (H ⊗[ℂ] H) →ₗᵢ[ℂ] UniformSpace.Completion (H ⊗[ℂ] H))
      (χ : H), ‖χ‖ = 1 ∧
      U (tensorPure ψ χ) = tensorPure ψ ψ ∧
      U (tensorPure φ χ) = tensorPure φ φ := by
  rintro ⟨U, χ, hχ, hUψ, hUφ⟩
  rcases no_cloning_overlap U hψ hφ hχ hUψ hUφ with h0 | h1
  · exact hinner h0
  · exact hne (eq_of_norm_one_inner_eq_one hψ hφ h1)

/-- **No-Cloning Theorem (Unitary)**: Non-orthogonal distinct unit states `ψ ≠ φ` with
`⟨ψ, φ⟩ ≠ 0` cannot be cloned by any unitary `H ⊗̂ H ≃ₗᵢ[ℂ] H ⊗̂ H`. -/
theorem no_cloning_unitary {H : Type*} [NormedAddCommGroup H] [InnerProductSpace ℂ H]
    {ψ φ : H} (hψ : ‖ψ‖ = 1) (hφ : ‖φ‖ = 1)
    (hinner : inner ℂ ψ φ ≠ 0) (hne : ψ ≠ φ) :
    ¬ ∃ (U : UniformSpace.Completion (H ⊗[ℂ] H) ≃ₗᵢ[ℂ] UniformSpace.Completion (H ⊗[ℂ] H))
      (χ : H), ‖χ‖ = 1 ∧
      U (tensorPure ψ χ) = tensorPure ψ ψ ∧
      U (tensorPure φ χ) = tensorPure φ φ := by
  rintro ⟨U, χ, hχ, hUψ, hUφ⟩
  exact no_cloning_isometry hψ hφ hinner hne ⟨U.toLinearIsometry, χ, hχ, hUψ, hUφ⟩

/-- **No-Cloning Ray Overlap Theorem**: Even up to arbitrary unit phases `c₁, c₂` (`‖c₁‖ = 1`,
`‖c₂‖ = 1`), cloning `ψ` and `φ` forces `‖⟨ψ, φ⟩‖ = 0 ∨ ‖⟨ψ, φ⟩‖ = 1`. -/
theorem no_cloning_ray_overlap {H : Type*} [NormedAddCommGroup H] [InnerProductSpace ℂ H]
    (U : UniformSpace.Completion (H ⊗[ℂ] H) →ₗᵢ[ℂ] UniformSpace.Completion (H ⊗[ℂ] H))
    {ψ φ χ : H} (_hψ : ‖ψ‖ = 1) (_hφ : ‖φ‖ = 1) (hχ : ‖χ‖ = 1)
    {c₁ c₂ : ℂ} (hc₁ : ‖c₁‖ = 1) (hc₂ : ‖c₂‖ = 1)
    (hUψ : U (tensorPure ψ χ) = c₁ • tensorPure ψ ψ)
    (hUφ : U (tensorPure φ χ) = c₂ • tensorPure φ φ) :
    ‖inner ℂ ψ φ‖ = 0 ∨ ‖inner ℂ ψ φ‖ = 1 := by
  have h := congrArg norm (U.inner_map_map (tensorPure ψ χ) (tensorPure φ χ))
  rw [hUψ, hUφ, inner_smul_left, inner_smul_right, inner_tensorPure, inner_tensorPure,
    inner_self_eq_one_of_norm_eq_one hχ, mul_one] at h
  simp only [norm_mul, Complex.norm_conj, hc₁, hc₂, one_mul] at h
  have hmul : ‖inner ℂ ψ φ‖ * (‖inner ℂ ψ φ‖ - 1) = 0 := by linarith
  rcases mul_eq_zero.mp hmul with h0 | h1
  · exact Or.inl h0
  · exact Or.inr (sub_eq_zero.mp h1)

/-- **No-Cloning Theorem for Rays (Isometry)**: Two non-orthogonal, non-collinear unit states
(`⟨ψ, φ⟩ ≠ 0` and `‖⟨ψ, φ⟩‖ < 1`) cannot be cloned by any linear isometry even up to arbitrary
unit phase factors `c₁, c₂`. -/
theorem no_cloning_ray {H : Type*} [NormedAddCommGroup H] [InnerProductSpace ℂ H]
    {ψ φ : H} (hψ : ‖ψ‖ = 1) (hφ : ‖φ‖ = 1)
    (hinner : inner ℂ ψ φ ≠ 0) (hlt : ‖inner ℂ ψ φ‖ < 1) :
    ¬ ∃ (U : UniformSpace.Completion (H ⊗[ℂ] H) →ₗᵢ[ℂ] UniformSpace.Completion (H ⊗[ℂ] H))
      (χ : H) (c₁ c₂ : ℂ), ‖χ‖ = 1 ∧ ‖c₁‖ = 1 ∧ ‖c₂‖ = 1 ∧
      U (tensorPure ψ χ) = c₁ • tensorPure ψ ψ ∧
      U (tensorPure φ χ) = c₂ • tensorPure φ φ := by
  rintro ⟨U, χ, c₁, c₂, hχ, hc₁, hc₂, hUψ, hUφ⟩
  rcases no_cloning_ray_overlap U hψ hφ hχ hc₁ hc₂ hUψ hUφ with h0 | h1
  · exact hinner (norm_eq_zero.mp h0)
  · exact absurd h1 (ne_of_lt hlt)

/-- **No-Cloning Theorem for Rays (Unitary)**: Two non-orthogonal, non-collinear unit states
(`⟨ψ, φ⟩ ≠ 0` and `‖⟨ψ, φ⟩‖ < 1`) cannot be cloned by any unitary even up to arbitrary unit
phase factors `c₁, c₂`. -/
theorem no_cloning_ray_unitary {H : Type*} [NormedAddCommGroup H] [InnerProductSpace ℂ H]
    {ψ φ : H} (hψ : ‖ψ‖ = 1) (hφ : ‖φ‖ = 1)
    (hinner : inner ℂ ψ φ ≠ 0) (hlt : ‖inner ℂ ψ φ‖ < 1) :
    ¬ ∃ (U : UniformSpace.Completion (H ⊗[ℂ] H) ≃ₗᵢ[ℂ] UniformSpace.Completion (H ⊗[ℂ] H))
      (χ : H) (c₁ c₂ : ℂ), ‖χ‖ = 1 ∧ ‖c₁‖ = 1 ∧ ‖c₂‖ = 1 ∧
      U (tensorPure ψ χ) = c₁ • tensorPure ψ ψ ∧
      U (tensorPure φ χ) = c₂ • tensorPure φ φ := by
  rintro ⟨U, χ, c₁, c₂, hχ, hc₁, hc₂, hUψ, hUφ⟩
  exact no_cloning_ray hψ hφ hinner hlt ⟨U.toLinearIsometry, χ, c₁, c₂, hχ, hc₁, hc₂, hUψ, hUφ⟩

end NoCloning

section NoDeleting

/-- **No-Deleting Ancilla Overlap Theorem**: If a linear isometry `U` on `(H ⊗̂ H) ⊗̂ A`
deletes a second copy of two non-orthogonal unit states `ψ, φ` (`⟨ψ, φ⟩ ≠ 0`) into a fixed
target state `χ`, moving any remaining information into ancilla states `aψ, aφ`, then
`⟨aψ, aφ⟩ = ⟨ψ, φ⟩`. -/
theorem no_deleting_ancilla_overlap
    {H A : Type*} [NormedAddCommGroup H] [InnerProductSpace ℂ H]
    [NormedAddCommGroup A] [InnerProductSpace ℂ A]
    (U : UniformSpace.Completion (UniformSpace.Completion (H ⊗[ℂ] H) ⊗[ℂ] A) →ₗᵢ[ℂ]
      UniformSpace.Completion (UniformSpace.Completion (H ⊗[ℂ] H) ⊗[ℂ] A))
    {ψ φ χ : H} {a₀ aψ aφ : A}
    (_hψ : ‖ψ‖ = 1) (_hφ : ‖φ‖ = 1) (hχ : ‖χ‖ = 1)
    (ha₀ : ‖a₀‖ = 1) (_haψ : ‖aψ‖ = 1) (_haφ : ‖aφ‖ = 1)
    (hUψ : U (tensorPure (tensorPure ψ ψ) a₀) = tensorPure (tensorPure ψ χ) aψ)
    (hUφ : U (tensorPure (tensorPure φ φ) a₀) = tensorPure (tensorPure φ χ) aφ)
    (hinner : inner ℂ ψ φ ≠ 0) :
    inner ℂ aψ aφ = inner ℂ ψ φ := by
  have h := linearIsometry_inner_map U (tensorPure (tensorPure ψ ψ) a₀) (tensorPure (tensorPure φ φ) a₀)
  rw [hUψ, hUφ, inner_tensorPure, inner_tensorPure, inner_tensorPure, inner_tensorPure,
    inner_self_eq_one_of_norm_eq_one hχ, inner_self_eq_one_of_norm_eq_one ha₀,
    mul_one, mul_one] at h
  exact mul_left_cancel₀ hinner h

/-- **No-Deleting Equal-Ancilla Corollary**: Under the hypotheses of `no_deleting_ancilla_overlap`,
if the final ancilla states coincide (`aψ = aφ`), then `ψ = φ`. -/
theorem no_deleting_eq_ancilla_imp_eq
    {H A : Type*} [NormedAddCommGroup H] [InnerProductSpace ℂ H]
    [NormedAddCommGroup A] [InnerProductSpace ℂ A]
    (U : UniformSpace.Completion (UniformSpace.Completion (H ⊗[ℂ] H) ⊗[ℂ] A) →ₗᵢ[ℂ]
      UniformSpace.Completion (UniformSpace.Completion (H ⊗[ℂ] H) ⊗[ℂ] A))
    {ψ φ χ : H} {a₀ aψ aφ : A}
    (hψ : ‖ψ‖ = 1) (hφ : ‖φ‖ = 1) (hχ : ‖χ‖ = 1)
    (ha₀ : ‖a₀‖ = 1) (haψ : ‖aψ‖ = 1) (haφ : ‖aφ‖ = 1)
    (hUψ : U (tensorPure (tensorPure ψ ψ) a₀) = tensorPure (tensorPure ψ χ) aψ)
    (hUφ : U (tensorPure (tensorPure φ φ) a₀) = tensorPure (tensorPure φ χ) aφ)
    (hinner : inner ℂ ψ φ ≠ 0) (heq : aψ = aφ) :
    ψ = φ := by
  have hov := no_deleting_ancilla_overlap U hψ hφ hχ ha₀ haψ haφ hUψ hUφ hinner
  rw [← heq, inner_self_eq_one_of_norm_eq_one haψ] at hov
  exact eq_of_norm_one_inner_eq_one hψ hφ hov.symm

/-- **No-Deleting Theorem (Isometry)**: Non-orthogonal distinct unit states `ψ ≠ φ` with
`⟨ψ, φ⟩ ≠ 0` cannot be deleted into a fixed state `χ` by any linear isometry on `(H ⊗̂ H) ⊗̂ A`
while leaving the ancilla in a state-independent unit state `a`. -/
theorem no_deleting_isometry
    {H A : Type*} [NormedAddCommGroup H] [InnerProductSpace ℂ H]
    [NormedAddCommGroup A] [InnerProductSpace ℂ A]
    {ψ φ : H} (hψ : ‖ψ‖ = 1) (hφ : ‖φ‖ = 1)
    (hinner : inner ℂ ψ φ ≠ 0) (hne : ψ ≠ φ) :
    ¬ ∃ (U : UniformSpace.Completion (UniformSpace.Completion (H ⊗[ℂ] H) ⊗[ℂ] A) →ₗᵢ[ℂ]
        UniformSpace.Completion (UniformSpace.Completion (H ⊗[ℂ] H) ⊗[ℂ] A))
      (χ : H) (a₀ a : A),
      ‖χ‖ = 1 ∧ ‖a₀‖ = 1 ∧ ‖a‖ = 1 ∧
      U (tensorPure (tensorPure ψ ψ) a₀) = tensorPure (tensorPure ψ χ) a ∧
      U (tensorPure (tensorPure φ φ) a₀) = tensorPure (tensorPure φ χ) a := by
  rintro ⟨U, χ, a₀, a, hχ, ha₀, ha, hUψ, hUφ⟩
  exact hne (no_deleting_eq_ancilla_imp_eq U hψ hφ hχ ha₀ ha ha hUψ hUφ hinner rfl)

/-- **No-Deleting Theorem (Unitary)**: Non-orthogonal distinct unit states `ψ ≠ φ` with
`⟨ψ, φ⟩ ≠ 0` cannot be deleted into a fixed state `χ` by any unitary on `(H ⊗̂ H) ⊗̂ A` while
leaving the ancilla in a state-independent unit state `a`. -/
theorem no_deleting_unitary
    {H A : Type*} [NormedAddCommGroup H] [InnerProductSpace ℂ H]
    [NormedAddCommGroup A] [InnerProductSpace ℂ A]
    {ψ φ : H} (hψ : ‖ψ‖ = 1) (hφ : ‖φ‖ = 1)
    (hinner : inner ℂ ψ φ ≠ 0) (hne : ψ ≠ φ) :
    ¬ ∃ (U : UniformSpace.Completion (UniformSpace.Completion (H ⊗[ℂ] H) ⊗[ℂ] A) ≃ₗᵢ[ℂ]
        UniformSpace.Completion (UniformSpace.Completion (H ⊗[ℂ] H) ⊗[ℂ] A))
      (χ : H) (a₀ a : A),
      ‖χ‖ = 1 ∧ ‖a₀‖ = 1 ∧ ‖a‖ = 1 ∧
      U (tensorPure (tensorPure ψ ψ) a₀) = tensorPure (tensorPure ψ χ) a ∧
      U (tensorPure (tensorPure φ φ) a₀) = tensorPure (tensorPure φ χ) a := by
  rintro ⟨U, χ, a₀, a, hχ, ha₀, ha, hUψ, hUφ⟩
  exact no_deleting_isometry hψ hφ hinner hne ⟨U.toLinearIsometry, χ, a₀, a, hχ, ha₀, ha, hUψ, hUφ⟩

end NoDeleting

end DotProduct.QuantumInfo
