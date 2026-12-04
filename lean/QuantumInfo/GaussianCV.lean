import QuantumInfo.Basic
import QuantumInfo.BosonicEntropy

/-!
# Continuous-Variable Gaussian Quantum Information

This file formalizes continuous-variable Gaussian quantum information primitives:

1. **Symplectic Group `Sp(2n, ℝ)`:** Canonical symplectic form `symplecticForm`,
   `symplecticForm_transpose`, `symplecticForm_sq`, predicate `IsSymplectic`, group closure
   (`isSymplectic_one`, `isSymplectic_mul`, `isSymplectic_inv`), transpose-inverse formula
   `isSymplectic_transpose_inv`, and transpose closure `isSymplectic_transpose`.
2. **Multimode Robertson–Schrödinger Uncertainty:** `IsQuantumCovariance`, derivation from
   canonical commutation relations on arbitrary complex Hilbert spaces
   (`robertson_schrodinger_of_ccr`), one-mode Robertson–Schrödinger and Heisenberg bounds
   (`robertson_schrodinger_one_mode`, `heisenberg_one_mode`), symplectic covariance
   (`symplectic_preserves_quantumCov`, `symplectic_preserves_quantumCov_transpose`), and
   strict positive definiteness (`quantumCov_posDef`).
3. **Williamson Normal Form Theorem:** Real skew-symmetric orthogonal normal form
   (`skewSymm_orthogonal_normalForm`), existence of Williamson symplectic diagonalization
   (`williamson_exists`), and symplectic-eigenvalue characterization of uncertainty
   (`williamson_uncertainty_iff`).
4. **Gaussian Entropy & Two-Mode Squeezed Vacuum (TMSV / EPR):** `gaussianEntropy`,
   `gaussianEntropy_nonneg`, `gaussianEntropy_eq_zero_iff`, explicit symplectic two-mode
   squeezer `twoModeSqueeze`, covariance `tmsCov`, reduced one-mode covariance `tmsReducedCov`,
   and strict positivity of entanglement entropy (`tms_entanglement_entropy_eq`,
   `tms_entanglement_entropy_pos`).
-/

namespace DotProduct.QuantumInfo

open Matrix
open scoped ComplexOrder

section SymplecticGroup

/-- Canonical `2n × 2n` real symplectic form `Ω = [[0, I_n], [-I_n, 0]]`. -/
def symplecticForm (n : ℕ) : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ :=
  Matrix.fromBlocks 0 1 (-1) 0

lemma symplecticForm_eq_neg_J (n : ℕ) :
    symplecticForm n = -Matrix.J (Fin n) ℝ := by
  rw [symplecticForm, Matrix.J, Matrix.fromBlocks_neg, neg_zero, neg_neg]

@[simp]
theorem symplecticForm_transpose (n : ℕ) :
    (symplecticForm n)ᵀ = -symplecticForm n := by
  rw [symplecticForm_eq_neg_J, Matrix.transpose_neg, Matrix.J_transpose, neg_neg]

@[simp]
theorem symplecticForm_sq (n : ℕ) :
    symplecticForm n * symplecticForm n = -1 := by
  rw [symplecticForm_eq_neg_J, neg_mul_neg, Matrix.J_squared]

theorem symplecticForm_det_ne_zero (n : ℕ) :
    (symplecticForm n).det ≠ 0 := by
  intro h0
  have h1 : (symplecticForm n * symplecticForm n).det =
      (-1 : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ).det := by
    rw [symplecticForm_sq]
  rw [Matrix.det_mul, h0, zero_mul, Matrix.det_neg, Fintype.card_sum, Matrix.det_one, mul_one] at h1
  have hev : Even (Fintype.card (Fin n) + Fintype.card (Fin n)) := Even.add_self _
  rw [hev.neg_one_pow] at h1
  norm_num at h1

/-- Predicate characterizing real symplectic matrices `S ∈ Sp(2n, ℝ)`: `Sᵀ * Ω * S = Ω`. -/
def IsSymplectic {n : ℕ} (S : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ) : Prop :=
  Sᵀ * symplecticForm n * S = symplecticForm n

lemma isSymplectic_iff_mem_symplecticGroup {n : ℕ}
    (S : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ) :
    IsSymplectic S ↔ S ∈ Matrix.symplecticGroup (Fin n) ℝ := by
  rw [IsSymplectic, symplecticForm_eq_neg_J, _root_.SymplecticGroup.mem_iff']
  simp only [Matrix.mul_neg, Matrix.neg_mul, neg_inj]

theorem isSymplectic_one {n : ℕ} :
    IsSymplectic (1 : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ) := by
  simp [IsSymplectic]

theorem isSymplectic_mul {n : ℕ} {S T : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ}
    (hS : IsSymplectic S) (hT : IsSymplectic T) : IsSymplectic (S * T) := by
  rw [isSymplectic_iff_mem_symplecticGroup] at hS hT ⊢
  exact (Matrix.symplecticGroup (Fin n) ℝ).mul_mem hS hT

theorem isSymplectic_isUnit {n : ℕ} {S : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ}
    (hS : IsSymplectic S) : IsUnit S := by
  rw [isSymplectic_iff_mem_symplecticGroup] at hS
  exact (Matrix.isUnit_iff_isUnit_det S).mpr (_root_.SymplecticGroup.symplectic_det hS)

theorem isSymplectic_det {n : ℕ} {S : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ}
    (hS : IsSymplectic S) : S.det = 1 := by
  rw [isSymplectic_iff_mem_symplecticGroup] at hS
  exact _root_.SymplecticGroup.det_eq_one hS

theorem isSymplectic_transpose_inv {n : ℕ} {S : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ}
    (hS : IsSymplectic S) :
    S⁻¹ = -(symplecticForm n) * Sᵀ * symplecticForm n := by
  rw [isSymplectic_iff_mem_symplecticGroup] at hS
  rw [_root_.SymplecticGroup.inv_eq_symplectic_inv S hS, symplecticForm_eq_neg_J]
  simp

theorem isSymplectic_transpose {n : ℕ} {S : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ}
    (hS : IsSymplectic S) : IsSymplectic Sᵀ := by
  rw [isSymplectic_iff_mem_symplecticGroup] at hS ⊢
  exact _root_.SymplecticGroup.transpose_mem hS

theorem isSymplectic_mul_transpose {n : ℕ} {S : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ}
    (hS : IsSymplectic S) : S * symplecticForm n * Sᵀ = symplecticForm n := by
  have h := isSymplectic_transpose hS
  simpa [IsSymplectic] using h

theorem isSymplectic_inv {n : ℕ} {S : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ}
    (hS : IsSymplectic S) : IsSymplectic S⁻¹ := by
  rw [isSymplectic_iff_mem_symplecticGroup] at hS ⊢
  let g : Matrix.symplecticGroup (Fin n) ℝ := ⟨S, hS⟩
  have hcoe : (↑g⁻¹ : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ) = S⁻¹ :=
    _root_.SymplecticGroup.coe_inv' g
  rw [← hcoe]
  exact g⁻¹.2

theorem isSymplectic_inv_transpose {n : ℕ} {S : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ}
    (hS : IsSymplectic S) : IsSymplectic (Sᵀ)⁻¹ :=
  isSymplectic_inv (isSymplectic_transpose hS)

end SymplecticGroup

section Uncertainty

/-- Quantum covariance matrix condition (multimode Robertson–Schrödinger uncertainty):
`σ` is real symmetric and `σ + i (ħ / 2) Ω ≥ 0` as a complex Hermitian matrix. -/
def IsQuantumCovariance {n : ℕ} (ħ : ℝ)
    (σ : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ) : Prop :=
  σ.IsSymm ∧
    (σ.map Complex.ofReal +
      (Complex.I * (ħ / 2 : ℂ)) • ((symplecticForm n).map Complex.ofReal)).PosSemidef

/-- Centred operator `R̃ x := R x - ⟨ψ, R ψ⟩ x`. -/
noncomputable def centeredOp {H : Type*} [NormedAddCommGroup H] [InnerProductSpace ℂ H]
    (ψ : H) (T : H →ₗ[ℂ] H) : H →ₗ[ℂ] H :=
  T - (inner ℂ ψ (T ψ)) • LinearMap.id

@[simp]
theorem centeredOp_apply {H : Type*} [NormedAddCommGroup H] [InnerProductSpace ℂ H]
    (ψ : H) (T : H →ₗ[ℂ] H) (x : H) :
    centeredOp ψ T x = T x - (inner ℂ ψ (T ψ)) • x := rfl

/-- Real symmetric covariance matrix of linear operators `R` in state `ψ`:
`σ j k := (1 / 2) * Re (⟨R̃ j ψ, R̃ k ψ⟩ + ⟨R̃ k ψ, R̃ j ψ⟩)`. -/
noncomputable def ccrCovariance {n : ℕ} {H : Type*} [NormedAddCommGroup H] [InnerProductSpace ℂ H]
    (ψ : H) (R : Fin n ⊕ Fin n → (H →ₗ[ℂ] H)) :
    Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ :=
  fun j k =>
    (1 / 2 : ℝ) *
      (inner ℂ (centeredOp ψ (R j) ψ) (centeredOp ψ (R k) ψ) +
       inner ℂ (centeredOp ψ (R k) ψ) (centeredOp ψ (R j) ψ)).re

/-- Multimode Robertson–Schrödinger uncertainty relation derived from canonical commutation
relations `R j (R k ψ) - R k (R j ψ) = (i ħ Ω_{jk}) ψ` for symmetric operators `R` on a unit
state `ψ`. -/
theorem robertson_schrodinger_of_ccr {n : ℕ} {H : Type*}
    [NormedAddCommGroup H] [InnerProductSpace ℂ H]
    {ψ : H} (hψ : ‖ψ‖ = 1) {ħ : ℝ} (R : Fin n ⊕ Fin n → (H →ₗ[ℂ] H))
    (hR_symm : ∀ j x y, inner ℂ (R j x) y = inner ℂ x (R j y))
    (hccr : ∀ j k, R j (R k ψ) - R k (R j ψ) =
      (Complex.I * (ħ : ℂ) * (symplecticForm n j k : ℂ)) • ψ) :
    IsQuantumCovariance ħ (ccrCovariance ψ R) := by
  let Rtilde : Fin n ⊕ Fin n → (H →ₗ[ℂ] H) := fun j => centeredOp ψ (R j)
  have hRtilde_symm : ∀ j x y, inner ℂ (Rtilde j x) y = inner ℂ x (Rtilde j y) := by
    intro j x y
    have hreal : starRingEnd ℂ (inner ℂ ψ (R j ψ)) = inner ℂ ψ (R j ψ) := by
      rw [inner_conj_symm, hR_symm]
    simp only [Rtilde, centeredOp_apply, inner_sub_left, inner_sub_right, inner_smul_left,
      inner_smul_right, hR_symm, hreal]
  have hRtilde_ccr : ∀ j k, Rtilde j (Rtilde k ψ) - Rtilde k (Rtilde j ψ) =
      (Complex.I * (ħ : ℂ) * (symplecticForm n j k : ℂ)) • ψ := by
    intro j k
    have hexp : ∀ a b, Rtilde a (Rtilde b ψ) =
        R a (R b ψ) - (inner ℂ ψ (R b ψ)) • R a ψ - (inner ℂ ψ (R a ψ)) • R b ψ +
          (inner ℂ ψ (R a ψ) * inner ℂ ψ (R b ψ)) • ψ := by
      intro a b
      simp only [Rtilde, centeredOp_apply, map_sub, map_smul, smul_sub, smul_smul,
        mul_comm (inner ℂ ψ (R b ψ)) (inner ℂ ψ (R a ψ))]
      abel
    rw [hexp j k, hexp k j]
    have hdiff :
        (R j (R k ψ) - inner ℂ ψ (R k ψ) • R j ψ - inner ℂ ψ (R j ψ) • R k ψ +
          (inner ℂ ψ (R j ψ) * inner ℂ ψ (R k ψ)) • ψ) -
        (R k (R j ψ) - inner ℂ ψ (R j ψ) • R k ψ - inner ℂ ψ (R k ψ) • R j ψ +
          (inner ℂ ψ (R k ψ) * inner ℂ ψ (R j ψ)) • ψ) =
        R j (R k ψ) - R k (R j ψ) := by
      rw [mul_comm (inner ℂ ψ (R k ψ)) (inner ℂ ψ (R j ψ))]
      abel
    rw [hdiff, hccr j k]
  have hsymm : (ccrCovariance ψ R).IsSymm := by
    ext j k
    simp [ccrCovariance, add_comm]
  let G : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℂ :=
    fun j k => inner ℂ (Rtilde j ψ) (Rtilde k ψ)
  have hG_herm : G.IsHermitian := by
    ext j k
    exact inner_conj_symm _ _
  have hG_psd : G.PosSemidef := by
    refine Matrix.PosSemidef.of_dotProduct_mulVec_nonneg hG_herm fun z => ?_
    let w : H := ∑ j, z j • Rtilde j ψ
    have hcalc : star z ⬝ᵥ (G *ᵥ z) = inner ℂ w w := by
      rw [show w = ∑ j, z j • Rtilde j ψ from rfl, sum_inner]
      simp only [dotProduct, mulVec]
      refine Finset.sum_congr rfl fun j _ => ?_
      rw [inner_sum, Finset.mul_sum]
      refine Finset.sum_congr rfl fun k _ => ?_
      simp only [Pi.star_apply, inner_smul_left, inner_smul_right, starRingEnd_apply, G]
      ring
    rw [hcalc, inner_self_eq_norm_sq_to_K, RCLike.ofReal_eq_complex_ofReal, ← Complex.ofReal_pow]
    exact Complex.zero_le_real.mpr (sq_nonneg _)
  have hG_eq : G = (ccrCovariance ψ R).map Complex.ofReal +
      (Complex.I * (ħ / 2 : ℂ)) • ((symplecticForm n).map Complex.ofReal) := by
    ext j k
    have hsum : (ccrCovariance ψ R j k : ℂ) = (1 / 2 : ℂ) * (G j k + G k j) := by
      have hconj : G k j = starRingEnd ℂ (G j k) := by
        dsimp [G]
        exact (inner_conj_symm _ _).symm
      have hre : G j k + G k j = ((2 * (G j k).re : ℝ) : ℂ) := by
        rw [hconj, Complex.add_conj]
      have hre_real : (G j k + G k j).re = 2 * (G j k).re := by
        rw [hre, Complex.ofReal_re]
      have hccr_eq : ccrCovariance ψ R j k = (1 / 2 : ℝ) * (G j k + G k j).re := rfl
      rw [hccr_eq, hre_real, hre]
      push_cast
      ring
    have hcomm : G j k - G k j = Complex.I * (ħ : ℂ) * (symplecticForm n j k : ℂ) := by
      have h1 : G j k = inner ℂ ψ (Rtilde j (Rtilde k ψ)) := hRtilde_symm j ψ (Rtilde k ψ)
      have h2 : G k j = inner ℂ ψ (Rtilde k (Rtilde j ψ)) := hRtilde_symm k ψ (Rtilde j ψ)
      have hψψ : inner ℂ ψ ψ = (1 : ℂ) := by
        rw [inner_self_eq_norm_sq_to_K, hψ]
        simp
      rw [h1, h2, ← inner_sub_right, hRtilde_ccr j k, inner_smul_right, hψψ, mul_one]
    simp only [Matrix.add_apply, Matrix.smul_apply, Matrix.map_apply, smul_eq_mul]
    rw [hsum]
    linear_combination (1 / 2 : ℂ) * hcomm
  refine ⟨hsymm, ?_⟩
  rwa [← hG_eq]

private def finTwoEquivSum : Fin 2 ≃ Fin 1 ⊕ Fin 1 where
  toFun := ![Sum.inl 0, Sum.inr 0]
  invFun := Sum.elim (fun _ => 0) (fun _ => 1)
  left_inv i := by fin_cases i <;> rfl
  right_inv j := by rcases j with i | i <;> fin_cases i <;> rfl

/-- One-mode Robertson–Schrödinger uncertainty inequality:
`σ_xx σ_pp - σ_xp² ≥ (ħ / 2)²`. -/
theorem robertson_schrodinger_one_mode {ħ : ℝ}
    {σ : Matrix (Fin 1 ⊕ Fin 1) (Fin 1 ⊕ Fin 1) ℝ} (hσ : IsQuantumCovariance ħ σ) :
    σ (Sum.inl 0) (Sum.inl 0) * σ (Sum.inr 0) (Sum.inr 0) -
      (σ (Sum.inl 0) (Sum.inr 0)) ^ 2 ≥ (ħ / 2) ^ 2 := by
  let M : Matrix (Fin 1 ⊕ Fin 1) (Fin 1 ⊕ Fin 1) ℂ :=
    σ.map Complex.ofReal + (Complex.I * (ħ / 2 : ℂ)) • ((symplecticForm 1).map Complex.ofReal)
  have hM_psd : (M.submatrix finTwoEquivSum finTwoEquivSum).PosSemidef := hσ.2.submatrix finTwoEquivSum
  have hdet_nonneg : (0 : ℂ) ≤ (M.submatrix finTwoEquivSum finTwoEquivSum).det := hM_psd.det_nonneg
  have hre_nonneg : 0 ≤ ((M.submatrix finTwoEquivSum finTwoEquivSum).det).re :=
    (Complex.nonneg_iff.mp hdet_nonneg).1
  have hsymm01 : σ (Sum.inr 0) (Sum.inl 0) = σ (Sum.inl 0) (Sum.inr 0) :=
    hσ.1.apply (Sum.inl 0) (Sum.inr 0)
  have hdet_eq : (M.submatrix finTwoEquivSum finTwoEquivSum).det =
      ((σ (Sum.inl 0) (Sum.inl 0) * σ (Sum.inr 0) (Sum.inr 0) -
        (σ (Sum.inl 0) (Sum.inr 0)) ^ 2 - (ħ / 2) ^ 2 : ℝ) : ℂ) := by
    rw [Matrix.det_fin_two]
    simp only [M, Matrix.submatrix_apply, finTwoEquivSum, Equiv.coe_fn_mk,
      Matrix.cons_val_zero, Matrix.cons_val_one, Matrix.add_apply, Matrix.smul_apply,
      Matrix.map_apply, smul_eq_mul, symplecticForm, Matrix.fromBlocks_apply₁₁,
      Matrix.fromBlocks_apply₁₂, Matrix.fromBlocks_apply₂₁, Matrix.fromBlocks_apply₂₂,
      Matrix.zero_apply, Matrix.one_apply_eq, Matrix.neg_apply, hsymm01]
    push_cast
    ring_nf
    simp [Complex.I_sq]
    ring
  rw [hdet_eq, Complex.ofReal_re] at hre_nonneg
  linarith

/-- One-mode Heisenberg uncertainty inequality: `σ_xx σ_pp ≥ (ħ / 2)²`. -/
theorem heisenberg_one_mode {ħ : ℝ}
    {σ : Matrix (Fin 1 ⊕ Fin 1) (Fin 1 ⊕ Fin 1) ℝ} (hσ : IsQuantumCovariance ħ σ) :
    σ (Sum.inl 0) (Sum.inl 0) * σ (Sum.inr 0) (Sum.inr 0) ≥ (ħ / 2) ^ 2 := by
  have hrs := robertson_schrodinger_one_mode hσ
  nlinarith [sq_nonneg (σ (Sum.inl 0) (Sum.inr 0))]

/-- Symplectic congruence `Sᵀ * σ * S` preserves quantum covariance matrices. -/
theorem symplectic_preserves_quantumCov_transpose {n : ℕ} {ħ : ℝ}
    {S σ : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ}
    (hS : IsSymplectic S) (hσ : IsQuantumCovariance ħ σ) :
    IsQuantumCovariance ħ (Sᵀ * σ * S) := by
  refine ⟨?_, ?_⟩
  · rw [Matrix.IsSymm, Matrix.transpose_mul, Matrix.transpose_mul, Matrix.transpose_transpose,
      hσ.1.eq, Matrix.mul_assoc]
  · let SC : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℂ := S.map Complex.ofReal
    have hSC_conj : SCᴴ = Sᵀ.map Complex.ofReal := by
      ext i j; simp [SC]
    have hmap_mul : ∀ A B : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ,
        (A * B).map Complex.ofReal = A.map Complex.ofReal * B.map Complex.ofReal := by
      intro A B
      ext i j
      simp [Matrix.mul_apply]
    have hΩ : (symplecticForm n).map Complex.ofReal =
        SCᴴ * ((symplecticForm n).map Complex.ofReal) * SC := by
      rw [hSC_conj, ← hmap_mul, ← hmap_mul, hS]
    have hσ' : (Sᵀ * σ * S).map Complex.ofReal = SCᴴ * (σ.map Complex.ofReal) * SC := by
      rw [hSC_conj, ← hmap_mul, ← hmap_mul]
    have hconj :
        (Sᵀ * σ * S).map Complex.ofReal +
          (Complex.I * (ħ / 2 : ℂ)) • ((symplecticForm n).map Complex.ofReal) =
        SCᴴ * (σ.map Complex.ofReal +
          (Complex.I * (ħ / 2 : ℂ)) • ((symplecticForm n).map Complex.ofReal)) * SC := by
      rw [hσ']
      conv_lhs => rw [hΩ]
      simp only [Matrix.mul_add, Matrix.add_mul, Matrix.mul_smul, Matrix.smul_mul]
    rw [hconj]
    exact hσ.2.conjTranspose_mul_mul_same SC

/-- Symplectic congruence `S * σ * Sᵀ` preserves quantum covariance matrices. -/
theorem symplectic_preserves_quantumCov {n : ℕ} {ħ : ℝ}
    {S σ : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ}
    (hS : IsSymplectic S) (hσ : IsQuantumCovariance ħ σ) :
    IsQuantumCovariance ħ (S * σ * Sᵀ) := by
  simpa using symplectic_preserves_quantumCov_transpose (isSymplectic_transpose hS) hσ

private lemma quadForm_quantumCov_real_pairs {n : ℕ} {ħ : ℝ}
    {σ : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ} (hσ : IsQuantumCovariance ħ σ)
    (u v : Fin n ⊕ Fin n → ℝ) :
    0 ≤ u ⬝ᵥ (σ *ᵥ u) + v ⬝ᵥ (σ *ᵥ v) - ħ * (u ⬝ᵥ (symplecticForm n *ᵥ v)) := by
  let M : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℂ :=
    σ.map Complex.ofReal + (Complex.I * (ħ / 2 : ℂ)) • ((symplecticForm n).map Complex.ofReal)
  let z : Fin n ⊕ Fin n → ℂ := fun i => (u i : ℂ) + Complex.I * (v i : ℂ)
  have hnonneg : (0 : ℂ) ≤ star z ⬝ᵥ (M *ᵥ z) := hσ.2.dotProduct_mulVec_nonneg z
  have hre : 0 ≤ (star z ⬝ᵥ (M *ᵥ z)).re := (Complex.nonneg_iff.mp hnonneg).1
  have hΩ_vu : v ⬝ᵥ (symplecticForm n *ᵥ u) = -(u ⬝ᵥ (symplecticForm n *ᵥ v)) := by
    simp only [dotProduct, mulVec, Finset.mul_sum, ← Finset.sum_neg_distrib]
    rw [Finset.sum_comm]
    refine Finset.sum_congr rfl fun i _ => Finset.sum_congr rfl fun j _ => ?_
    have hskew : symplecticForm n j i = -symplecticForm n i j := by
      have := congrArg (fun A => A i j) (symplecticForm_transpose n)
      simpa using this
    rw [hskew]
    ring
  have hz_star : star z = fun i => (u i : ℂ) - Complex.I * (v i : ℂ) := by
    ext i; simp [z, sub_eq_add_neg]
  have hre_term : ∀ i j : Fin n ⊕ Fin n,
      (((u i : ℂ) - Complex.I * (v i : ℂ)) *
        (((σ i j : ℂ) + Complex.I * (ħ / 2 : ℂ) * (symplecticForm n i j : ℂ)) *
          ((u j : ℂ) + Complex.I * (v j : ℂ)))).re =
      u i * σ i j * u j + v i * σ i j * v j -
        (ħ / 2) * (u i * symplecticForm n i j * v j - v i * symplecticForm n i j * u j) := by
    intro i j
    simp [Complex.mul_re, Complex.mul_im, Complex.add_re, Complex.add_im, Complex.sub_re,
      Complex.sub_im]
    ring
  have hexp : (star z ⬝ᵥ (M *ᵥ z)).re =
      u ⬝ᵥ (σ *ᵥ u) + v ⬝ᵥ (σ *ᵥ v) - ħ * (u ⬝ᵥ (symplecticForm n *ᵥ v)) := by
    conv_lhs =>
      simp only [dotProduct, mulVec, hz_star, M, z, Matrix.add_apply, Matrix.smul_apply,
        Matrix.map_apply, smul_eq_mul, Finset.mul_sum, Complex.re_sum]
      simp only [hre_term, Finset.sum_sub_distrib, Finset.sum_add_distrib, ← Finset.mul_sum]
    have h1 : ∀ a b : Fin n ⊕ Fin n → ℝ, ∀ A : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ,
        ∑ i, ∑ j, a i * A i j * b j = a ⬝ᵥ (A *ᵥ b) := by
      intro a b A
      simp only [dotProduct, mulVec, Finset.mul_sum, mul_assoc]
    rw [h1 u u σ, h1 v v σ, h1 u v (symplecticForm n), h1 v u (symplecticForm n), hΩ_vu]
    ring
  rw [hexp] at hre
  exact hre

/-- Every quantum covariance matrix with `ħ > 0` is strictly positive definite. -/
theorem quantumCov_posDef {n : ℕ} {ħ : ℝ} (hħ : 0 < ħ)
    {σ : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ} (hσ : IsQuantumCovariance ħ σ) :
    σ.PosDef := by
  refine Matrix.PosDef.of_dotProduct_mulVec_pos (Matrix.isHermitian_iff_isSymm.mpr hσ.1) fun u hu => ?_
  have hu2 : 0 < u ⬝ᵥ u := by
    obtain ⟨i, hi⟩ := Function.ne_iff.mp hu
    exact Finset.sum_pos' (fun j _ => mul_self_nonneg (u j))
      ⟨i, Finset.mem_univ i, mul_self_pos.mpr hi⟩
  let w : Fin n ⊕ Fin n → ℝ := -(symplecticForm n *ᵥ u)
  let d : ℝ := w ⬝ᵥ (σ *ᵥ w)
  have hd : 0 ≤ d := by
    have h0 := quadForm_quantumCov_real_pairs hσ w 0
    simpa [d] using h0
  let t : ℝ := (d + 1) / (ħ * (u ⬝ᵥ u))
  have hpair := quadForm_quantumCov_real_pairs hσ (t • u) w
  have hwΩ : (t • u) ⬝ᵥ (symplecticForm n *ᵥ w) = t * (u ⬝ᵥ u) := by
    simp only [w, mulVec_neg, smul_dotProduct, smul_eq_mul, mulVec_mulVec,
      symplecticForm_sq, Matrix.neg_mulVec, Matrix.one_mulVec, neg_neg]
  have htu : (t • u) ⬝ᵥ (σ *ᵥ (t • u)) = t ^ 2 * (u ⬝ᵥ (σ *ᵥ u)) := by
    simp only [smul_dotProduct, mulVec_smul, dotProduct_smul, smul_eq_mul]
    ring
  have hht : ħ * (t * (u ⬝ᵥ u)) = d + 1 := by
    dsimp [t]
    have hden : ħ * (u ⬝ᵥ u) ≠ 0 := (mul_pos hħ hu2).ne'
    field_simp [hden]
  rw [htu, hwΩ, hht] at hpair
  have h1 : 1 ≤ t ^ 2 * (u ⬝ᵥ (σ *ᵥ u)) := by linarith
  by_contra hle
  push Not at hle
  have h2 : t ^ 2 * (u ⬝ᵥ (σ *ᵥ u)) ≤ 0 := mul_nonpos_of_nonneg_of_nonpos (sq_nonneg t) hle
  linarith

end Uncertainty

section Williamson

/-- Helper induction for real skew-symmetric normal form on any finite-dimensional real
inner product space of dimension `2n`. -/
private theorem skewAdjoint_normal_form_aux :
    ∀ (n : ℕ) {V : Type*} [NormedAddCommGroup V] [InnerProductSpace ℝ V] [FiniteDimensional ℝ V],
      Module.finrank ℝ V = 2 * n →
      ∀ (T : V →ₗ[ℝ] V), (∀ x y : V, inner ℝ (T x) y = -inner ℝ x (T y)) →
      Function.Injective T →
      ∃ (b : OrthonormalBasis (Fin n ⊕ Fin n) ℝ V) (lam : Fin n → ℝ),
        (∀ k, 0 < lam k) ∧
        (∀ k, T (b (Sum.inl k)) = -(lam k) • b (Sum.inr k)) ∧
        (∀ k, T (b (Sum.inr k)) = lam k • b (Sum.inl k))
  | 0, V, _, _, _, hdim, T, _, _ => by
    have hsub : Subsingleton V := Module.finrank_zero_iff.mp (by omega)
    let vec : Fin 0 ⊕ Fin 0 → V := fun i => Sum.elim Fin.elim0 Fin.elim0 i
    have hon : Orthonormal ℝ vec := by
      rw [orthonormal_iff_ite]
      rintro (i | i) <;> exact Fin.elim0 i
    have hspan : ⊤ ≤ Submodule.span ℝ (Set.range vec) := by
      intro x _
      rw [Subsingleton.elim x 0]
      exact Submodule.zero_mem _
    refine ⟨OrthonormalBasis.mk hon hspan, Fin.elim0, ?_, ?_, ?_⟩ <;>
      intro k <;> exact Fin.elim0 k
  | n + 1, V, _, _, _, hdim, T, hT_skew, hT_inj => by
    let A : V →ₗ[ℝ] V := -(T.comp T)
    have hA_symm : A.IsSymmetric := by
      intro x y
      simp only [A, LinearMap.neg_apply, LinearMap.comp_apply, inner_neg_left, inner_neg_right,
        hT_skew]
      ring
    let i0 : Fin (2 * (n + 1)) := ⟨0, by omega⟩
    let bA := hA_symm.eigenvectorBasis hdim
    let u : V := bA i0
    let μ : ℝ := hA_symm.eigenvalues hdim i0
    have hu_norm : ‖u‖ = 1 := bA.orthonormal.1 i0
    have hu_ne : u ≠ 0 := fun h => by simp [h] at hu_norm
    have hAu : A u = μ • u := hA_symm.apply_eigenvectorBasis hdim i0
    have hTu_ne : T u ≠ 0 := by
      intro h0
      exact hu_ne (hT_inj (by simpa using h0))
    have hTu_sq : inner ℝ (T u) (T u) = μ := by
      have h1 : inner ℝ (T u) (T u) = inner ℝ u (A u) := by
        rw [hT_skew u (T u)]
        simp [A]
      rw [hAu, inner_smul_right, real_inner_self_eq_norm_sq u, hu_norm, one_pow, mul_one] at h1
      exact h1
    have hμ_pos : 0 < μ := by
      rw [← hTu_sq, real_inner_self_eq_norm_sq]
      exact sq_pos_of_ne_zero (norm_ne_zero_iff.mpr hTu_ne)
    let lam0 : ℝ := Real.sqrt μ
    have hlam0_pos : 0 < lam0 := Real.sqrt_pos.mpr hμ_pos
    have hlam0_sq : lam0 ^ 2 = μ := Real.sq_sqrt hμ_pos.le
    let v : V := (-lam0⁻¹) • T u
    have hTu_eq : T u = (-lam0) • v := by
      simp [v, smul_smul, hlam0_pos.ne']
    have hTv_eq : T v = lam0 • u := by
      have hTTu : T (T u) = -(μ • u) := neg_eq_iff_eq_neg.mp hAu
      change T ((-lam0⁻¹) • T u) = lam0 • u
      rw [map_smul, hTTu, smul_neg, neg_smul, neg_neg, smul_smul, ← hlam0_sq, sq,
        ← mul_assoc, inv_mul_cancel₀ hlam0_pos.ne', one_mul]
    have hu_Tu : inner ℝ u (T u) = 0 := by
      linarith [hT_skew u u, real_inner_comm (T u) u]
    have huv_ortho : inner ℝ u v = 0 := by
      change inner ℝ u ((-lam0⁻¹) • T u) = 0
      rw [inner_smul_right, hu_Tu, mul_zero]
    have hvu_ortho : inner ℝ v u = 0 := by
      rw [real_inner_comm]
      exact huv_ortho
    have hv_norm : ‖v‖ = 1 := by
      have hvv : inner ℝ v v = 1 := by
        change inner ℝ ((-lam0⁻¹) • T u) ((-lam0⁻¹) • T u) = 1
        rw [inner_smul_left, inner_smul_right, starRingEnd_apply, star_trivial, hTu_sq, ← hlam0_sq]
        field_simp [hlam0_pos.ne']
      rw [real_inner_self_eq_norm_sq] at hvv
      nlinarith [norm_nonneg v]
    let uv : Fin 2 → V := ![u, v]
    have huv_on : Orthonormal ℝ uv := by
      rw [orthonormal_iff_ite]
      intro i j
      fin_cases i <;> fin_cases j <;>
        simp [uv, hu_norm, hv_norm, huv_ortho, hvu_ortho]
    let W : Submodule ℝ V := Submodule.span ℝ (Set.range uv)
    have hW_dim : Module.finrank ℝ W = 2 := by
      simpa using finrank_span_eq_card huv_on.linearIndependent
    let V' : Submodule ℝ V := Wᗮ
    have hV'_dim : Module.finrank ℝ V' = 2 * n := by
      have hsum := W.finrank_add_finrank_orthogonal
      change Module.finrank ℝ W + Module.finrank ℝ V' = Module.finrank ℝ V at hsum
      rw [hW_dim, hdim] at hsum
      omega
    have hV'_inv : ∀ x ∈ V', T x ∈ V' := by
      intro x hx
      rw [Submodule.mem_orthogonal] at hx ⊢
      intro w hw
      have hw_mem : w ∈ Submodule.span ℝ (Set.range uv) := hw
      rw [Submodule.mem_span_range_iff_exists_fun] at hw_mem
      obtain ⟨c, rfl⟩ := hw_mem
      have hx0 : inner ℝ u x = 0 := hx u (Submodule.subset_span ⟨0, rfl⟩)
      have hx1 : inner ℝ v x = 0 := hx v (Submodule.subset_span ⟨1, rfl⟩)
      have hTu_x : inner ℝ u (T x) = 0 := by
        have h := hT_skew u x
        rw [hTu_eq, inner_smul_left, hx1] at h
        linarith
      have hTv_x : inner ℝ v (T x) = 0 := by
        have h := hT_skew v x
        rw [hTv_eq, inner_smul_left, hx0] at h
        linarith
      simp only [Fin.sum_univ_two, uv, Matrix.cons_val_zero, Matrix.cons_val_one,
        inner_add_left, inner_smul_left, hTu_x, hTv_x, mul_zero, add_zero]
    let T' : V' →ₗ[ℝ] V' := T.restrict hV'_inv
    have hT'_skew : ∀ x y : V', inner ℝ (T' x) y = -inner ℝ x (T' y) := by
      intro x y
      exact hT_skew (x : V) (y : V)
    have hT'_inj : Function.Injective T' := by
      intro x y hxy
      apply Subtype.ext
      exact hT_inj (congrArg Subtype.val hxy)
    obtain ⟨b', lam', hlam'_pos, hT'_inl, hT'_inr⟩ :=
      skewAdjoint_normal_form_aux n hV'_dim T' hT'_skew hT'_inj
    let vec : Fin (n + 1) ⊕ Fin (n + 1) → V :=
      Sum.elim
        (Fin.cons u (fun k => (b' (Sum.inl k) : V)))
        (Fin.cons v (fun k => (b' (Sum.inr k) : V)))
    let lam : Fin (n + 1) → ℝ := Fin.cons lam0 lam'
    have hvec_on : Orthonormal ℝ vec := by
      rw [orthonormal_iff_ite]
      have hu_mem : u ∈ W := Submodule.subset_span ⟨0, rfl⟩
      have hv_mem : v ∈ W := Submodule.subset_span ⟨1, rfl⟩
      have h_ortho_u : ∀ j : Fin n ⊕ Fin n, inner ℝ u (b' j : V) = 0 := fun j =>
        (Submodule.mem_orthogonal W _).mp (b' j).2 u hu_mem
      have h_ortho_v : ∀ j : Fin n ⊕ Fin n, inner ℝ v (b' j : V) = 0 := fun j =>
        (Submodule.mem_orthogonal W _).mp (b' j).2 v hv_mem
      have h_ortho_u' : ∀ j : Fin n ⊕ Fin n, inner ℝ (b' j : V) u = 0 := fun j => by
        rw [real_inner_comm]; exact h_ortho_u j
      have h_ortho_v' : ∀ j : Fin n ⊕ Fin n, inner ℝ (b' j : V) v = 0 := fun j => by
        rw [real_inner_comm]; exact h_ortho_v j
      have h_b' : ∀ i j : Fin n ⊕ Fin n, inner ℝ (b' i : V) (b' j : V) = if i = j then 1 else 0 :=
        fun i j => orthonormal_iff_ite.mp b'.orthonormal i j
      intro i j
      rcases i with i | i <;> rcases j with j | j <;>
        induction i using Fin.cases with
        | zero =>
          induction j using Fin.cases with
          | zero =>
            simp [vec, hu_norm, hv_norm, huv_ortho, hvu_ortho]
          | succ j =>
            simp [vec, h_ortho_u, h_ortho_v, (Fin.succ_ne_zero j).symm]
        | succ i =>
          induction j using Fin.cases with
          | zero =>
            simp [vec, h_ortho_u', h_ortho_v', Fin.succ_ne_zero i]
          | succ j =>
            simp [vec, h_b']
    have hspan : ⊤ ≤ Submodule.span ℝ (Set.range vec) := by
      have hfin : Module.finrank ℝ (Submodule.span ℝ (Set.range vec)) = Module.finrank ℝ V := by
        rw [finrank_span_eq_card hvec_on.linearIndependent, Fintype.card_sum, Fintype.card_fin,
          hdim]
        ring
      exact (Submodule.eq_top_of_finrank_eq hfin).ge
    refine ⟨OrthonormalBasis.mk hvec_on hspan, lam, ?_, ?_, ?_⟩
    · intro k
      induction k using Fin.cases with
      | zero => exact hlam0_pos
      | succ k => exact hlam'_pos k
    · intro k
      induction k using Fin.cases with
      | zero =>
        simp [vec, lam, hTu_eq]
      | succ k =>
        have hcoe := congrArg Subtype.val (hT'_inl k)
        simpa [vec, lam, T'] using hcoe
    · intro k
      induction k using Fin.cases with
      | zero =>
        simp [vec, lam, hTv_eq]
      | succ k =>
        have hcoe := congrArg Subtype.val (hT'_inr k)
        simpa [vec, lam, T'] using hcoe

/-- Orthogonal normal form for any invertible real skew-symmetric `2n × 2n` matrix `K`:
there exist an orthogonal matrix `O` (`Oᵀ * O = 1`) and `λ : Fin n → ℝ` (`∀ k, 0 < λ k`)
with `Oᵀ * K * O = [[0, diag(λ)], [-diag(λ), 0]]`. -/
theorem skewSymm_orthogonal_normalForm {n : ℕ}
    {K : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ}
    (hK_skew : Kᵀ = -K) (hK_det : K.det ≠ 0) :
    ∃ (O : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ) (lam : Fin n → ℝ),
      Oᵀ * O = 1 ∧ (∀ k, 0 < lam k) ∧
      Oᵀ * K * O = Matrix.fromBlocks 0 (Matrix.diagonal lam) (-Matrix.diagonal lam) 0 := by
  let V := EuclideanSpace ℝ (Fin n ⊕ Fin n)
  let T : V →ₗ[ℝ] V := Matrix.toEuclideanLin K
  have hT_inner : ∀ u w : V, inner ℝ (T u) w = w.ofLp ⬝ᵥ (K *ᵥ u.ofLp) := by
    intro u w
    rw [PiLp.inner_apply]
    rfl
  have hT_skew : ∀ x y : V, inner ℝ (T x) y = -inner ℝ x (T y) := by
    intro x y
    rw [hT_inner x y, real_inner_comm, hT_inner y x]
    simp only [dotProduct, mulVec, Finset.mul_sum, ← Finset.sum_neg_distrib]
    rw [Finset.sum_comm]
    refine Finset.sum_congr rfl fun i _ => Finset.sum_congr rfl fun j _ => ?_
    have h := congrArg (fun A => A i j) hK_skew
    simp only [Matrix.transpose_apply, Matrix.neg_apply] at h
    rw [h]
    ring
  have hT_inj : Function.Injective T := by
    have hunit : IsUnit K := (Matrix.isUnit_iff_isUnit_det K).mpr (isUnit_iff_ne_zero.mpr hK_det)
    have hmul : Function.Injective K.mulVec := Matrix.mulVec_injective_of_isUnit hunit
    intro x y hxy
    apply PiLp.ext
    have hxy' : K *ᵥ x.ofLp = K *ᵥ y.ofLp := congrArg WithLp.ofLp hxy
    exact congrFun (hmul hxy')
  have hdim : Module.finrank ℝ V = 2 * n := by
    dsimp [V]
    rw [finrank_euclideanSpace, Fintype.card_sum, Fintype.card_fin]
    ring
  obtain ⟨b, lam, hlam_pos, hT_inl, hT_inr⟩ :=
    skewAdjoint_normal_form_aux n hdim T hT_skew hT_inj
  let O : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ :=
    (EuclideanSpace.basisFun (Fin n ⊕ Fin n) ℝ).toBasis.toMatrix b.toBasis
  have hO_orth : Oᵀ * O = 1 := by
    have hmem := OrthonormalBasis.toMatrix_orthonormalBasis_mem_orthogonal
      (EuclideanSpace.basisFun (Fin n ⊕ Fin n) ℝ) b
    rwa [Matrix.mem_orthogonalGroup_iff'] at hmem
  have hO_entry : ∀ r i, O r i = (b i).ofLp r := by
    intro r i
    simp [O, Module.Basis.toMatrix_apply, EuclideanSpace.basisFun_repr]
  have hOKO_inner : ∀ i j, (Oᵀ * K * O) i j = inner ℝ (b i) (T (b j)) := by
    intro i j
    rw [real_inner_comm, hT_inner (b j) (b i)]
    simp only [Matrix.mul_apply, Matrix.transpose_apply, hO_entry, dotProduct, mulVec,
      Finset.mul_sum, Finset.sum_mul]
    rw [Finset.sum_comm]
    refine Finset.sum_congr rfl fun r _ => Finset.sum_congr rfl fun s _ => ?_
    ring
  have hO_form : Oᵀ * K * O = Matrix.fromBlocks 0 (Matrix.diagonal lam) (-Matrix.diagonal lam) 0 := by
    have h_on := orthonormal_iff_ite.mp b.orthonormal
    ext (i | i) (j | j)
    · rw [hOKO_inner, hT_inl j, inner_smul_right, h_on (Sum.inl i) (Sum.inr j)]
      simp
    · rw [hOKO_inner, hT_inr j, inner_smul_right, h_on (Sum.inl i) (Sum.inl j)]
      by_cases hij : i = j <;> simp [hij]
    · rw [hOKO_inner, hT_inl j, inner_smul_right, h_on (Sum.inr i) (Sum.inr j)]
      by_cases hij : i = j <;> simp [hij]
    · rw [hOKO_inner, hT_inr j, inner_smul_right, h_on (Sum.inr i) (Sum.inl j)]
      simp
  exact ⟨O, lam, hO_orth, hlam_pos, hO_form⟩

/-- Principal symmetric matrix square root of a real positive definite matrix. -/
noncomputable def realMatSqrt {ι : Type*} [Fintype ι] [DecidableEq ι]
    {σ : Matrix ι ι ℝ} (hσ : σ.PosDef) : Matrix ι ι ℝ :=
  let U : Matrix ι ι ℝ := hσ.1.eigenvectorUnitary
  U * Matrix.diagonal (fun i => Real.sqrt (hσ.1.eigenvalues i)) * Uᵀ

/-- Inverse of the principal symmetric matrix square root of a real positive definite matrix. -/
noncomputable def realMatInvSqrt {ι : Type*} [Fintype ι] [DecidableEq ι]
    {σ : Matrix ι ι ℝ} (hσ : σ.PosDef) : Matrix ι ι ℝ :=
  let U : Matrix ι ι ℝ := hσ.1.eigenvectorUnitary
  U * Matrix.diagonal (fun i => (Real.sqrt (hσ.1.eigenvalues i))⁻¹) * Uᵀ

lemma realMatInvSqrt_isSymm {ι : Type*} [Fintype ι] [DecidableEq ι]
    {σ : Matrix ι ι ℝ} (hσ : σ.PosDef) : (realMatInvSqrt hσ).IsSymm := by
  dsimp [realMatInvSqrt]
  simp [Matrix.IsSymm, Matrix.transpose_mul, Matrix.mul_assoc]

lemma realMatSqrt_mul_self {ι : Type*} [Fintype ι] [DecidableEq ι]
    {σ : Matrix ι ι ℝ} (hσ : σ.PosDef) :
    realMatSqrt hσ * realMatSqrt hσ = σ := by
  let U : Matrix ι ι ℝ := hσ.1.eigenvectorUnitary
  have hU : Uᵀ * U = 1 := by
    simpa [U, Matrix.star_eq_conjTranspose] using
      (Unitary.coe_star_mul_self hσ.1.eigenvectorUnitary)
  have hspec : σ = U * Matrix.diagonal hσ.1.eigenvalues * Uᵀ := by
    simpa [U, Unitary.conjStarAlgAut_apply, Matrix.star_eq_conjTranspose, Function.comp_def] using
      hσ.1.spectral_theorem
  have hdiag :
      Matrix.diagonal (fun i => Real.sqrt (hσ.1.eigenvalues i)) *
        Matrix.diagonal (fun i => Real.sqrt (hσ.1.eigenvalues i)) =
      Matrix.diagonal hσ.1.eigenvalues := by
    rw [Matrix.diagonal_mul_diagonal]
    exact congrArg Matrix.diagonal (funext fun i => Real.mul_self_sqrt (hσ.eigenvalues_pos i).le)
  calc realMatSqrt hσ * realMatSqrt hσ
      = U * Matrix.diagonal (fun i => Real.sqrt (hσ.1.eigenvalues i)) * (Uᵀ * U) *
          Matrix.diagonal (fun i => Real.sqrt (hσ.1.eigenvalues i)) * Uᵀ := by
        dsimp [realMatSqrt, U]
        simp only [Matrix.mul_assoc]
    _ = U * (Matrix.diagonal (fun i => Real.sqrt (hσ.1.eigenvalues i)) *
          Matrix.diagonal (fun i => Real.sqrt (hσ.1.eigenvalues i))) * Uᵀ := by
        rw [hU, Matrix.mul_one]
        simp only [Matrix.mul_assoc]
    _ = U * Matrix.diagonal hσ.1.eigenvalues * Uᵀ := by rw [hdiag]
    _ = σ := hspec.symm

lemma realMatSqrt_mul_invSqrt {ι : Type*} [Fintype ι] [DecidableEq ι]
    {σ : Matrix ι ι ℝ} (hσ : σ.PosDef) :
    realMatSqrt hσ * realMatInvSqrt hσ = 1 := by
  let U : Matrix ι ι ℝ := hσ.1.eigenvectorUnitary
  have hU1 : Uᵀ * U = 1 := by
    simpa [U, Matrix.star_eq_conjTranspose] using
      (Unitary.coe_star_mul_self hσ.1.eigenvectorUnitary)
  have hU2 : U * Uᵀ = 1 := by
    simpa [U, Matrix.star_eq_conjTranspose] using
      (Unitary.coe_mul_star_self hσ.1.eigenvectorUnitary)
  have hdiag :
      Matrix.diagonal (fun i => Real.sqrt (hσ.1.eigenvalues i)) *
        Matrix.diagonal (fun i => (Real.sqrt (hσ.1.eigenvalues i))⁻¹) = 1 := by
    rw [Matrix.diagonal_mul_diagonal, ← Matrix.diagonal_one]
    exact congrArg Matrix.diagonal (funext fun i => by
      have hpos : 0 < Real.sqrt (hσ.1.eigenvalues i) := Real.sqrt_pos.mpr (hσ.eigenvalues_pos i)
      exact mul_inv_cancel₀ hpos.ne')
  calc realMatSqrt hσ * realMatInvSqrt hσ
      = U * (Matrix.diagonal (fun i => Real.sqrt (hσ.1.eigenvalues i)) *
          ((Uᵀ * U) * Matrix.diagonal (fun i => (Real.sqrt (hσ.1.eigenvalues i))⁻¹))) * Uᵀ := by
        dsimp [realMatSqrt, realMatInvSqrt, U]
        simp only [Matrix.mul_assoc]
    _ = U * 1 * Uᵀ := by rw [hU1, Matrix.one_mul, hdiag]
    _ = 1 := by rw [Matrix.mul_one, hU2]

lemma realMatInvSqrt_conj_eq_one {ι : Type*} [Fintype ι] [DecidableEq ι]
    {σ : Matrix ι ι ℝ} (hσ : σ.PosDef) :
    realMatInvSqrt hσ * σ * realMatInvSqrt hσ = 1 := by
  have hAB : realMatSqrt hσ * realMatInvSqrt hσ = 1 := realMatSqrt_mul_invSqrt hσ
  have hBA : realMatInvSqrt hσ * realMatSqrt hσ = 1 := mul_eq_one_comm.mp hAB
  calc realMatInvSqrt hσ * σ * realMatInvSqrt hσ
      = realMatInvSqrt hσ * (realMatSqrt hσ * realMatSqrt hσ) * realMatInvSqrt hσ := by
        rw [realMatSqrt_mul_self]
    _ = (realMatInvSqrt hσ * realMatSqrt hσ) * (realMatSqrt hσ * realMatInvSqrt hσ) := by
        simp only [Matrix.mul_assoc]
    _ = 1 := by rw [hBA, hAB, Matrix.one_mul]

lemma realMatInvSqrt_det_ne_zero {ι : Type*} [Fintype ι] [DecidableEq ι]
    {σ : Matrix ι ι ℝ} (hσ : σ.PosDef) : (realMatInvSqrt hσ).det ≠ 0 := by
  intro h0
  have h1 := congrArg Matrix.det (realMatSqrt_mul_invSqrt hσ)
  rw [Matrix.det_mul, h0, mul_zero, Matrix.det_one] at h1
  exact zero_ne_one h1

/-- **Williamson Normal Form Theorem:** Every real positive-definite `2n × 2n` matrix `σ` can
be symplectically diagonalized into normal-mode form `Sᵀ * σ * S = diag(ν, ν)` with `ν k > 0`. -/
theorem williamson_exists {n : ℕ}
    {σ : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ} (hσ : σ.PosDef) :
    ∃ (S : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ) (ν : Fin n → ℝ),
      IsSymplectic S ∧ (∀ k, 0 < ν k) ∧
      Sᵀ * σ * S = Matrix.fromBlocks (Matrix.diagonal ν) 0 0 (Matrix.diagonal ν) := by
  let B := realMatInvSqrt hσ
  have hB_symm : B.IsSymm := realMatInvSqrt_isSymm hσ
  let K : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ := B * symplecticForm n * B
  have hK_skew : Kᵀ = -K := by
    simp only [K, Matrix.transpose_mul, hB_symm.eq, symplecticForm_transpose, Matrix.mul_neg,
      Matrix.neg_mul, Matrix.mul_assoc]
  have hK_det : K.det ≠ 0 := by
    simp only [K, Matrix.det_mul]
    exact mul_ne_zero (mul_ne_zero (realMatInvSqrt_det_ne_zero hσ) (symplecticForm_det_ne_zero n))
      (realMatInvSqrt_det_ne_zero hσ)
  obtain ⟨O, lam, hO_orth, hlam_pos, hOKO⟩ := skewSymm_orthogonal_normalForm hK_skew hK_det
  let ν : Fin n → ℝ := fun k => (lam k)⁻¹
  let s : Fin n → ℝ := fun k => Real.sqrt (ν k)
  let M : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ :=
    Matrix.fromBlocks (Matrix.diagonal s) 0 0 (Matrix.diagonal s)
  have hM_symm : M.IsSymm := by
    simp [M, Matrix.IsSymm]
  let S : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ := B * O * M
  have hν_pos : ∀ k, 0 < ν k := fun k => inv_pos.mpr (hlam_pos k)
  have hs_sq : ∀ k, s k * s k = ν k := fun k => Real.mul_self_sqrt (hν_pos k).le
  have hS_symp : IsSymplectic S := by
    rw [IsSymplectic]
    calc Sᵀ * symplecticForm n * S
        = Mᵀ * (Oᵀ * (Bᵀ * symplecticForm n * B) * O) * M := by
          simp only [S, Matrix.transpose_mul, Matrix.mul_assoc]
      _ = M * (Oᵀ * K * O) * M := by
          rw [hM_symm.eq, hB_symm.eq]
      _ = Matrix.fromBlocks (Matrix.diagonal s) 0 0 (Matrix.diagonal s) *
            Matrix.fromBlocks 0 (Matrix.diagonal lam) (-Matrix.diagonal lam) 0 *
            Matrix.fromBlocks (Matrix.diagonal s) 0 0 (Matrix.diagonal s) := by
          rw [hOKO]
      _ = Matrix.fromBlocks 0 (Matrix.diagonal (fun k => s k * lam k * s k))
            (-(Matrix.diagonal (fun k => s k * lam k * s k))) 0 := by
          simp only [Matrix.fromBlocks_multiply, Matrix.mul_zero, Matrix.zero_mul,
            add_zero, zero_add, Matrix.mul_neg, Matrix.neg_mul, Matrix.diagonal_mul_diagonal]
          rw [Matrix.fromBlocks_inj]
          refine ⟨neg_zero, ?_, ?_, rfl⟩
          · exact congrArg Matrix.diagonal (funext fun k => by ring)
          · exact congrArg (fun d => -(Matrix.diagonal d)) (funext fun k => by ring)
      _ = symplecticForm n := by
          have hdiag : Matrix.diagonal (fun k => s k * lam k * s k) = 1 := by
            rw [← Matrix.diagonal_one]
            exact congrArg Matrix.diagonal (funext fun k => by
              calc s k * lam k * s k = (s k * s k) * lam k := by ring
                _ = (lam k)⁻¹ * lam k := by rw [hs_sq k]
                _ = 1 := inv_mul_cancel₀ (hlam_pos k).ne')
          rw [hdiag, symplecticForm]
  have hS_diag : Sᵀ * σ * S = Matrix.fromBlocks (Matrix.diagonal ν) 0 0 (Matrix.diagonal ν) := by
    calc Sᵀ * σ * S
        = Mᵀ * Oᵀ * (Bᵀ * σ * B) * O * M := by
          simp only [S, Matrix.transpose_mul, Matrix.mul_assoc]
      _ = M * (Oᵀ * 1 * O) * M := by
          rw [hM_symm.eq, hB_symm.eq, realMatInvSqrt_conj_eq_one hσ]
          simp only [Matrix.mul_assoc]
      _ = M * M := by
          rw [Matrix.mul_one, hO_orth, Matrix.mul_one]
      _ = Matrix.fromBlocks (Matrix.diagonal ν) 0 0 (Matrix.diagonal ν) := by
          simp only [M, Matrix.fromBlocks_multiply, Matrix.mul_zero, Matrix.zero_mul,
            add_zero, zero_add, Matrix.diagonal_mul_diagonal]
          rw [Matrix.fromBlocks_inj]
          refine ⟨?_, rfl, rfl, ?_⟩ <;> exact congrArg Matrix.diagonal (funext fun k => hs_sq k)
  exact ⟨S, ν, hS_symp, hν_pos, hS_diag⟩

/-- Williamson normal-form uncertainty characterization: for `ħ > 0` and any symplectic `S`
bringing `σ` to `diag(ν, ν)`, `σ` is a valid quantum covariance matrix iff `ν k ≥ ħ / 2` for
every mode `k`. -/
theorem williamson_uncertainty_iff {n : ℕ} {ħ : ℝ} (hħ : 0 < ħ)
    {σ S : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ} {ν : Fin n → ℝ}
    (hS : IsSymplectic S)
    (hdiag : Sᵀ * σ * S = Matrix.fromBlocks (Matrix.diagonal ν) 0 0 (Matrix.diagonal ν)) :
    IsQuantumCovariance ħ σ ↔ ∀ k, ħ / 2 ≤ ν k := by
  let D : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ :=
    Matrix.fromBlocks (Matrix.diagonal ν) 0 0 (Matrix.diagonal ν)
  have hunit : IsUnit S := isSymplectic_isUnit hS
  have hdet : IsUnit S.det := (Matrix.isUnit_iff_isUnit_det S).mp hunit
  have hSinv_symp : IsSymplectic S⁻¹ := isSymplectic_inv hS
  have hσ_eq : (S⁻¹)ᵀ * D * S⁻¹ = σ := by
    have h1 : Sᵀ * (σ * S) = D := by rw [← Matrix.mul_assoc]; exact hdiag
    have hdetT : IsUnit Sᵀ.det := by simpa [Matrix.det_transpose] using hdet
    calc (S⁻¹)ᵀ * D * S⁻¹
        = (Sᵀ)⁻¹ * (Sᵀ * (σ * S)) * S⁻¹ := by rw [Matrix.transpose_nonsing_inv, h1]
      _ = ((Sᵀ)⁻¹ * Sᵀ) * (σ * S) * S⁻¹ := by simp only [Matrix.mul_assoc]
      _ = σ * (S * S⁻¹) := by
          rw [Matrix.nonsing_inv_mul _ hdetT, Matrix.one_mul, Matrix.mul_assoc]
      _ = σ := by rw [Matrix.mul_nonsing_inv _ hdet, Matrix.mul_one]
  have hcov_iff : IsQuantumCovariance ħ σ ↔ IsQuantumCovariance ħ D := by
    constructor
    · intro hσ
      dsimp only [D]
      rw [← hdiag]
      exact symplectic_preserves_quantumCov_transpose hS hσ
    · intro hD
      rw [← hσ_eq]
      exact symplectic_preserves_quantumCov_transpose hSinv_symp hD
  rw [hcov_iff]
  let M : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℂ :=
    D.map Complex.ofReal + (Complex.I * (ħ / 2 : ℂ)) • ((symplecticForm n).map Complex.ofReal)
  have hD_symm : D.IsSymm := by
    simp [D, Matrix.IsSymm]
  have hM_herm : M.IsHermitian := by
    ext i j
    simp only [M, Matrix.conjTranspose_apply, Matrix.add_apply, Matrix.smul_apply,
      Matrix.map_apply, smul_eq_mul, star_add, star_mul, Complex.star_def, Complex.conj_I,
      Complex.conj_ofReal, map_div₀, map_ofNat]
    rw [hD_symm.apply j i]
    have hΩ : symplecticForm n j i = -symplecticForm n i j := by
      have := congrArg (fun A => A i j) (symplecticForm_transpose n)
      simpa using this
    rw [hΩ]
    push_cast; ring
  have hquad : ∀ z : Fin n ⊕ Fin n → ℂ,
      star z ⬝ᵥ (M *ᵥ z) = ∑ k : Fin n,
        (((ν k : ℂ) * (star (z (Sum.inl k)) * z (Sum.inl k) +
            star (z (Sum.inr k)) * z (Sum.inr k))) +
          Complex.I * (ħ / 2 : ℂ) *
            (star (z (Sum.inl k)) * z (Sum.inr k) - star (z (Sum.inr k)) * z (Sum.inl k))) := by
    intro z
    have hMz_inl : ∀ k : Fin n,
        (M *ᵥ z) (Sum.inl k) = (ν k : ℂ) * z (Sum.inl k) + Complex.I * (ħ / 2 : ℂ) * z (Sum.inr k) := by
      intro k
      simp [M, D, symplecticForm, mulVec, dotProduct, Fintype.sum_sum_type,
        Matrix.diagonal_apply, Matrix.one_apply, apply_ite Complex.ofReal, mul_assoc]
    have hMz_inr : ∀ k : Fin n,
        (M *ᵥ z) (Sum.inr k) = -(Complex.I * (ħ / 2 : ℂ) * z (Sum.inl k)) + (ν k : ℂ) * z (Sum.inr k) := by
      intro k
      simp [M, D, symplecticForm, mulVec, dotProduct, Fintype.sum_sum_type,
        Matrix.diagonal_apply, Matrix.one_apply, apply_ite Complex.ofReal, mul_assoc]
    simp only [dotProduct, Fintype.sum_sum_type, Pi.star_apply, hMz_inl, hMz_inr,
      ← Finset.sum_add_distrib]
    refine Finset.sum_congr rfl fun k _ => ?_
    ring
  constructor
  · intro hD k
    let z : Fin n ⊕ Fin n → ℂ :=
      Sum.elim (fun i => if i = k then 1 else 0) (fun i => if i = k then Complex.I else 0)
    have h0 : (0 : ℂ) ≤ star z ⬝ᵥ (M *ᵥ z) := hD.2.dotProduct_mulVec_nonneg z
    have hsum : star z ⬝ᵥ (M *ᵥ z) = ((2 * ν k - ħ : ℝ) : ℂ) := by
      rw [hquad z]
      have hterm : ∀ j : Fin n,
          (((ν j : ℂ) * (star (z (Sum.inl j)) * z (Sum.inl j) +
              star (z (Sum.inr j)) * z (Sum.inr j))) +
            Complex.I * (ħ / 2 : ℂ) *
              (star (z (Sum.inl j)) * z (Sum.inr j) - star (z (Sum.inr j)) * z (Sum.inl j))) =
          if j = k then ((2 * ν k - ħ : ℝ) : ℂ) else 0 := by
        intro j
        by_cases hj : j = k
        · subst hj
          simp [z]
          ring_nf
          simp [Complex.I_sq]
          ring
        · simp [z, hj]
      simp_rw [hterm]
      simp
    rw [hsum] at h0
    have hre : 0 ≤ 2 * ν k - ħ := (Complex.nonneg_iff.mp h0).1
    linarith
  · intro hν
    refine ⟨hD_symm, Matrix.PosSemidef.of_dotProduct_mulVec_nonneg hM_herm fun z => ?_⟩
    rw [hquad z]
    refine Finset.sum_nonneg fun k _ => ?_
    let x := z (Sum.inl k)
    let y := z (Sum.inr k)
    have hid :
        (ν k : ℂ) * (star x * x + star y * y) +
          Complex.I * (ħ / 2 : ℂ) * (star x * y - star y * x) =
        ((ν k - ħ / 2 : ℝ) : ℂ) * (star x * x + star y * y) +
          ((ħ / 2 : ℝ) : ℂ) * (star (x + Complex.I * y) * (x + Complex.I * y)) := by
      simp only [star_add, star_mul, Complex.star_def, Complex.conj_I, Complex.ofReal_sub,
        Complex.ofReal_div, Complex.ofReal_ofNat]
      ring_nf
      simp [Complex.I_sq]
    rw [hid]
    have h1 : (0 : ℂ) ≤ ((ν k - ħ / 2 : ℝ) : ℂ) * (star x * x + star y * y) :=
      mul_nonneg (Complex.zero_le_real.mpr (sub_nonneg.mpr (hν k)))
        (add_nonneg (star_mul_self_nonneg x) (star_mul_self_nonneg y))
    have h2 : (0 : ℂ) ≤ ((ħ / 2 : ℝ) : ℂ) * (star (x + Complex.I * y) * (x + Complex.I * y)) :=
      mul_nonneg (Complex.zero_le_real.mpr (by linarith))
        (star_mul_self_nonneg (x + Complex.I * y))
    exact add_nonneg h1 h2

end Williamson

section GaussianEntropyAndTMSV

/-- Total von Neumann entropy of an `n`-mode Gaussian state with symplectic eigenvalues `ν`
in units of `ħ`: `∑ k, bosonicEntropy (ν k / ħ)`. -/
noncomputable def gaussianEntropy {n : ℕ} (ħ : ℝ) (ν : Fin n → ℝ) : ℝ :=
  ∑ k : Fin n, bosonicEntropy (ν k / ħ)

theorem gaussianEntropy_nonneg {n : ℕ} {ħ : ℝ} (hħ : 0 < ħ) {ν : Fin n → ℝ}
    (hν : ∀ k, ħ / 2 ≤ ν k) : 0 ≤ gaussianEntropy ħ ν := by
  refine Finset.sum_nonneg fun k _ => bosonicEntropy_nonneg ?_
  have hk : ħ / 2 ≤ ν k := hν k
  rw [le_div_iff₀ hħ]
  linarith

theorem gaussianEntropy_eq_zero_iff {n : ℕ} {ħ : ℝ} (hħ : 0 < ħ) {ν : Fin n → ℝ}
    (hν : ∀ k, ħ / 2 ≤ ν k) :
    gaussianEntropy ħ ν = 0 ↔ ∀ k, ν k = ħ / 2 := by
  have hterm : ∀ k : Fin n, 0 ≤ bosonicEntropy (ν k / ħ) := fun k => by
    refine bosonicEntropy_nonneg ?_
    rw [le_div_iff₀ hħ]
    linarith [hν k]
  rw [gaussianEntropy, Finset.sum_eq_zero_iff_of_nonneg fun k _ => hterm k]
  constructor
  · intro h k
    have hk : 1 / 2 ≤ ν k / ħ := by rw [le_div_iff₀ hħ]; linarith [hν k]
    have h0 := (bosonicEntropy_eq_zero_iff hk).mp (h k (Finset.mem_univ k))
    rw [div_eq_iff hħ.ne'] at h0
    linarith
  · intro h k _
    have hk : ν k / ħ = 1 / 2 := by rw [h k]; field_simp [hħ.ne']
    rw [hk, bosonicEntropy_half]

/-- Explicit two-mode squeezing symplectic matrix `S(r) ∈ Sp(4, ℝ)` in `(x₁, x₂, p₁, p₂)`
ordering. -/
noncomputable def twoModeSqueeze (r : ℝ) : Matrix (Fin 2 ⊕ Fin 2) (Fin 2 ⊕ Fin 2) ℝ :=
  Matrix.fromBlocks
    !![Real.cosh r, Real.sinh r; Real.sinh r, Real.cosh r] 0
    0 !![Real.cosh r, -Real.sinh r; -Real.sinh r, Real.cosh r]

@[simp]
theorem twoModeSqueeze_isSymm (r : ℝ) : (twoModeSqueeze r).IsSymm := by
  ext (i | i) (j | j) <;> fin_cases i <;> fin_cases j <;> simp [twoModeSqueeze]

theorem isSymplectic_twoModeSqueeze (r : ℝ) :
    IsSymplectic (twoModeSqueeze r) := by
  rw [IsSymplectic, (twoModeSqueeze_isSymm r).eq, twoModeSqueeze, symplecticForm,
    Matrix.fromBlocks_multiply, Matrix.fromBlocks_multiply]
  have h1 :
      !![Real.cosh r, Real.sinh r; Real.sinh r, Real.cosh r] *
        !![Real.cosh r, -Real.sinh r; -Real.sinh r, Real.cosh r] = (1 : Matrix (Fin 2) (Fin 2) ℝ) := by
    ext i j
    fin_cases i <;> fin_cases j <;> simp [Matrix.mul_apply, Fin.sum_univ_two]
    · linear_combination Real.cosh_sq_sub_sinh_sq r
    · ring
    · ring
    · linear_combination Real.cosh_sq_sub_sinh_sq r
  have h2 :
      !![Real.cosh r, -Real.sinh r; -Real.sinh r, Real.cosh r] *
        !![Real.cosh r, Real.sinh r; Real.sinh r, Real.cosh r] = (1 : Matrix (Fin 2) (Fin 2) ℝ) := by
    ext i j
    fin_cases i <;> fin_cases j <;> simp [Matrix.mul_apply, Fin.sum_univ_two]
    · linear_combination Real.cosh_sq_sub_sinh_sq r
    · ring
    · ring
    · linear_combination Real.cosh_sq_sub_sinh_sq r
  simp only [Matrix.zero_mul, Matrix.mul_zero, zero_add, add_zero, Matrix.mul_one,
    Matrix.mul_neg, Matrix.neg_mul, h1, h2, neg_zero]

/-- Vacuum covariance `(ħ / 2) • 1` is always a valid quantum covariance matrix for `0 ≤ ħ`. -/
theorem isQuantumCovariance_half_one {n : ℕ} {ħ : ℝ} (hħ : 0 ≤ ħ) :
    IsQuantumCovariance ħ ((ħ / 2) • (1 : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ)) := by
  have hsymm : ((ħ / 2) • (1 : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ)).IsSymm := by
    ext i j
    simp [Matrix.one_apply, eq_comm]
  let M : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℂ :=
    ((ħ / 2) • (1 : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ)).map Complex.ofReal +
      (Complex.I * (ħ / 2 : ℂ)) • ((symplecticForm n).map Complex.ofReal)
  have hM_herm : M.IsHermitian := by
    ext i j
    simp only [M, Matrix.conjTranspose_apply, Matrix.add_apply, Matrix.smul_apply,
      Matrix.map_apply, smul_eq_mul, star_add, star_mul, Complex.star_def, Complex.conj_I,
      Complex.conj_ofReal, map_div₀, map_ofNat]
    have h1 : (1 : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ) j i =
        (1 : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ) i j :=
      Matrix.isSymm_one.apply i j
    have hΩ : symplecticForm n j i = -symplecticForm n i j := by
      have := congrArg (fun A => A i j) (symplecticForm_transpose n)
      simpa using this
    rw [h1, hΩ]
    push_cast; ring
  refine ⟨hsymm, Matrix.PosSemidef.of_dotProduct_mulVec_nonneg hM_herm fun z => ?_⟩
  have hMz_inl : ∀ k : Fin n,
      (M *ᵥ z) (Sum.inl k) = (ħ / 2 : ℂ) * (z (Sum.inl k) + Complex.I * z (Sum.inr k)) := by
    intro k
    simp [M, symplecticForm, mulVec, dotProduct, Fintype.sum_sum_type, Matrix.one_apply,
      apply_ite Complex.ofReal]
    ring
  have hMz_inr : ∀ k : Fin n,
      (M *ᵥ z) (Sum.inr k) = (ħ / 2 : ℂ) * (-Complex.I * z (Sum.inl k) + z (Sum.inr k)) := by
    intro k
    simp [M, symplecticForm, mulVec, dotProduct, Fintype.sum_sum_type, Matrix.one_apply,
      apply_ite Complex.ofReal]
    ring
  have hquad : star z ⬝ᵥ (M *ᵥ z) =
      ((ħ / 2 : ℝ) : ℂ) * ∑ k : Fin n,
        star (z (Sum.inl k) + Complex.I * z (Sum.inr k)) *
          (z (Sum.inl k) + Complex.I * z (Sum.inr k)) := by
    simp only [dotProduct, Fintype.sum_sum_type, Pi.star_apply, hMz_inl, hMz_inr,
      ← Finset.sum_add_distrib, Finset.mul_sum]
    refine Finset.sum_congr rfl fun k _ => ?_
    simp only [star_add, star_mul, Complex.star_def, Complex.conj_I, Complex.ofReal_div,
      Complex.ofReal_ofNat]
    ring_nf
    simp [Complex.I_sq]
    ring
  rw [hquad]
  exact mul_nonneg (Complex.zero_le_real.mpr (by linarith))
    (Finset.sum_nonneg fun k _ => star_mul_self_nonneg _)

/-- Covariance matrix of the two-mode squeezed vacuum (TMSV / EPR) state with squeezing `r`. -/
noncomputable def tmsCov (ħ r : ℝ) : Matrix (Fin 2 ⊕ Fin 2) (Fin 2 ⊕ Fin 2) ℝ :=
  (ħ / 2) • (twoModeSqueeze r * (twoModeSqueeze r)ᵀ)

theorem tmsCov_isQuantumCovariance {ħ : ℝ} (hħ : 0 ≤ ħ) (r : ℝ) :
    IsQuantumCovariance ħ (tmsCov ħ r) := by
  have hcov : tmsCov ħ r =
      twoModeSqueeze r * ((ħ / 2) • (1 : Matrix (Fin 2 ⊕ Fin 2) (Fin 2 ⊕ Fin 2) ℝ)) *
        (twoModeSqueeze r)ᵀ := by
    rw [tmsCov, Matrix.mul_smul, Matrix.smul_mul, Matrix.mul_one]
  rw [hcov]
  exact symplectic_preserves_quantumCov (isSymplectic_twoModeSqueeze r)
    (isQuantumCovariance_half_one hħ)

/-- Reduced one-mode covariance matrix of the two-mode squeezed vacuum (mode 0, `(x₁, p₁)`). -/
noncomputable def tmsReducedCov (ħ r : ℝ) : Matrix (Fin 1 ⊕ Fin 1) (Fin 1 ⊕ Fin 1) ℝ :=
  (tmsCov ħ r).submatrix (Sum.map (fun _ => (0 : Fin 2)) (fun _ => (0 : Fin 2)))
    (Sum.map (fun _ => (0 : Fin 2)) (fun _ => (0 : Fin 2)))

theorem tmsReducedCov_eq (ħ r : ℝ) :
    tmsReducedCov ħ r = ((ħ / 2) * Real.cosh (2 * r)) • (1 : Matrix (Fin 1 ⊕ Fin 1) (Fin 1 ⊕ Fin 1) ℝ) := by
  ext (i | i) (j | j) <;> fin_cases i <;> fin_cases j <;>
    simp [tmsReducedCov, tmsCov, twoModeSqueeze, Matrix.mul_apply, Fin.sum_univ_two,
      Real.cosh_two_mul, sq]

theorem tms_entanglement_entropy_eq (r : ℝ) :
    bosonicEntropy (Real.cosh (2 * r) / 2) =
      (Real.cosh r) ^ 2 * Real.log ((Real.cosh r) ^ 2) -
        (Real.sinh r) ^ 2 * Real.log ((Real.sinh r) ^ 2) := by
  have hp : Real.cosh (2 * r) / 2 + 1 / 2 = (Real.cosh r) ^ 2 := by
    rw [Real.cosh_two_mul]
    linarith [Real.cosh_sq_sub_sinh_sq r]
  have hm : Real.cosh (2 * r) / 2 - 1 / 2 = (Real.sinh r) ^ 2 := by
    rw [Real.cosh_two_mul]
    linarith [Real.cosh_sq_sub_sinh_sq r]
  rw [bosonicEntropy, hp, hm]

theorem tms_entanglement_entropy_pos {r : ℝ} (hr : 0 < r) :
    0 < bosonicEntropy (Real.cosh (2 * r) / 2) := by
  have h1 : 1 < Real.cosh (2 * r) := Real.one_lt_cosh.mpr (by linarith)
  exact bosonicEntropy_pos (by linarith)

end GaussianEntropyAndTMSV

end DotProduct.QuantumInfo
