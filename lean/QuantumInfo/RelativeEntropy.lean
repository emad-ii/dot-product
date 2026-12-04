import QuantumInfo.Basic

/-!
# Quantum Relative Entropy, Klein's Inequality, and Subadditivity

This file formalizes finite-dimensional quantum information measures for strictly positive
density matrices `PosDefDensity ι` (`Matrix ι ι ℂ` with `M.PosDef` and `M.trace = 1`):

1. `PosDefDensity`, `conjUnitary`, and `maxMixed`.
2. Spectral matrix logarithm `matLog`, its Hermiticity, unitary covariance, diagonal formula,
   and additivity on Kronecker products (`matLog_kronecker`).
3. Von Neumann entropy `vnEntropy`, quantum relative entropy `relEntropy`, Klein's inequality
   (`klein_inequality` / `relEntropy_nonneg`), and equality characterization
   (`relEntropy_eq_zero_iff`).
4. Fundamental properties of von Neumann entropy (`vnEntropy_nonneg`, `vnEntropy_le_log_card`,
   `vnEntropy_unitary_invariant`).
5. Matrix partial traces `matPartialTraceR` and `matPartialTraceL`, product states
   `kroneckerDensity`, quantum mutual information `mutualInfo`, `mutualInfo_eq_relEntropy`,
   `vnEntropy_subadditivity`, `mutualInfo_nonneg`, and `mutualInfo_eq_zero_iff`.
-/

namespace DotProduct.QuantumInfo

open Matrix Unitary
open scoped ComplexOrder Kronecker

section PosDefDensity

variable {ι : Type*} [Fintype ι] [DecidableEq ι]

/-- A finite-dimensional strictly positive density matrix: `M : Matrix ι ι ℂ` that is
positive definite and has trace `1`. -/
structure PosDefDensity (ι : Type*) [Fintype ι] [DecidableEq ι] where
  M : Matrix ι ι ℂ
  posDef : M.PosDef
  trace_one : M.trace = 1

@[ext]
theorem PosDefDensity.ext {ρ σ : PosDefDensity ι} (h : ρ.M = σ.M) : ρ = σ := by
  cases ρ; cases σ; simp only at h; subst h; rfl

theorem PosDefDensity.isHermitian (ρ : PosDefDensity ι) : ρ.M.IsHermitian :=
  ρ.posDef.isHermitian

theorem PosDefDensity.posSemidef (ρ : PosDefDensity ι) : ρ.M.PosSemidef :=
  ρ.posDef.posSemidef

theorem PosDefDensity.nonempty (ρ : PosDefDensity ι) : Nonempty ι := by
  by_contra h
  rw [not_nonempty_iff] at h
  have ht : ρ.M.trace = 0 := by simp [Matrix.trace]
  rw [ρ.trace_one] at ht
  exact one_ne_zero ht

theorem PosDefDensity.eigenvalues_pos (ρ : PosDefDensity ι) (i : ι) :
    0 < ρ.posDef.isHermitian.eigenvalues i :=
  ρ.posDef.eigenvalues_pos i

theorem PosDefDensity.sum_eigenvalues (ρ : PosDefDensity ι) :
    ∑ i : ι, ρ.posDef.isHermitian.eigenvalues i = 1 := by
  have h := ρ.posDef.isHermitian.trace_eq_sum_eigenvalues
  rw [ρ.trace_one] at h
  have hre := congrArg Complex.re h
  simpa using hre.symm

theorem PosDefDensity.eigenvalues_le_one (ρ : PosDefDensity ι) (i : ι) :
    ρ.posDef.isHermitian.eigenvalues i ≤ 1 := by
  calc
    ρ.posDef.isHermitian.eigenvalues i ≤ ∑ k : ι, ρ.posDef.isHermitian.eigenvalues k :=
      Finset.single_le_sum (fun k _ => (ρ.eigenvalues_pos k).le) (Finset.mem_univ i)
    _ = 1 := ρ.sum_eigenvalues

/-- Helper stating that unitary conjugation preserves positive definiteness. -/
theorem posDef_conj_unitary (U : Matrix.unitaryGroup ι ℂ) {M : Matrix ι ι ℂ} (hM : M.PosDef) :
    ((U : Matrix ι ι ℂ) * M * star (U : Matrix ι ι ℂ)).PosDef :=
  Unitary.isUnit_coe.posDef_star_right_conjugate_iff.mpr hM

/-- Unitary conjugation of a `PosDefDensity` by `U : Matrix.unitaryGroup ι ℂ`. -/
def conjUnitary (U : Matrix.unitaryGroup ι ℂ) (ρ : PosDefDensity ι) : PosDefDensity ι where
  M := (U : Matrix ι ι ℂ) * ρ.M * star (U : Matrix ι ι ℂ)
  posDef := posDef_conj_unitary U ρ.posDef
  trace_one := by
    rw [Matrix.trace_mul_cycle, Unitary.coe_star_mul_self, Matrix.one_mul, ρ.trace_one]

/-- The maximally mixed state `(Fintype.card ι : ℂ)⁻¹ • 1` on a nonempty finite index type `ι`. -/
noncomputable def maxMixed (ι : Type*) [Fintype ι] [DecidableEq ι] [Nonempty ι] :
    PosDefDensity ι where
  M := ((Fintype.card ι : ℂ)⁻¹) • (1 : Matrix ι ι ℂ)
  posDef := by
    have hcard : (0 : ℝ) < (Fintype.card ι : ℝ) := by positivity
    have hinv : (0 : ℝ) < (Fintype.card ι : ℝ)⁻¹ := inv_pos.mpr hcard
    have hdiag : ((Fintype.card ι : ℂ)⁻¹) • (1 : Matrix ι ι ℂ) =
        Matrix.diagonal (fun _ : ι => Complex.ofReal (Fintype.card ι : ℝ)⁻¹) := by
      ext i j
      by_cases hij : i = j <;> simp [hij, Complex.ofReal_inv]
    rw [hdiag, Matrix.posDef_diagonal_iff]
    intro _
    exact Complex.zero_lt_real.mpr hinv
  trace_one := by
    have hcard : (Fintype.card ι : ℂ) ≠ 0 := by positivity
    simp [Matrix.trace_smul, hcard]

end PosDefDensity

section MatLog

variable {ι : Type*} [Fintype ι] [DecidableEq ι]

/-- Spectral matrix logarithm of a positive-definite matrix `M : Matrix ι ι ℂ`. -/
noncomputable def matLog {M : Matrix ι ι ℂ} (hM : M.PosDef) : Matrix ι ι ℂ :=
  let U : Matrix ι ι ℂ := hM.isHermitian.eigenvectorUnitary
  U * Matrix.diagonal (fun i => (Real.log (hM.isHermitian.eigenvalues i) : ℂ)) * star U

theorem matLog_eq_cfc {M : Matrix ι ι ℂ} (hM : M.PosDef) :
    matLog hM = cfc Real.log M := by
  rw [hM.isHermitian.cfc_eq]
  simp [matLog, Matrix.IsHermitian.cfc, Unitary.conjStarAlgAut_apply, Function.comp_def]

theorem matLog_congr {M N : Matrix ι ι ℂ} (hMN : M = N) (hM : M.PosDef) (hN : N.PosDef) :
    matLog hM = matLog hN := by
  subst hMN
  rfl

lemma continuousOn_log_spectrum {M : Matrix ι ι ℂ} (hM : M.PosDef) :
    ContinuousOn Real.log (spectrum ℝ M) := by
  refine Real.continuousOn_log.mono fun x hx => ?_
  rw [hM.isHermitian.spectrum_real_eq_range_eigenvalues] at hx
  obtain ⟨i, rfl⟩ := hx
  exact (hM.eigenvalues_pos i).ne'

theorem matLog_isHermitian {M : Matrix ι ι ℂ} (hM : M.PosDef) :
    (matLog hM).IsHermitian := by
  rw [matLog_eq_cfc, Matrix.isHermitian_iff_isSelfAdjoint]
  exact cfc_predicate Real.log M

theorem matLog_conj_unitary (U : Matrix.unitaryGroup ι ℂ) {M : Matrix ι ι ℂ} (hM : M.PosDef)
    (hUM : ((U : Matrix ι ι ℂ) * M * star (U : Matrix ι ι ℂ)).PosDef :=
      posDef_conj_unitary U hM) :
    matLog hUM = (U : Matrix ι ι ℂ) * matLog hM * star (U : Matrix ι ι ℂ) := by
  rw [matLog_eq_cfc hUM, matLog_eq_cfc hM]
  let φ : Matrix ι ι ℂ →⋆ₐ[ℝ] Matrix ι ι ℂ :=
    (Unitary.conjStarAlgAut ℂ (Matrix ι ι ℂ) U).toStarAlgHom.restrictScalars ℝ
  have hφ : Continuous φ := by
    change Continuous (fun A : Matrix ι ι ℂ => (U : Matrix ι ι ℂ) * A * star (U : Matrix ι ι ℂ))
    fun_prop
  have hmap := φ.map_cfc Real.log M (continuousOn_log_spectrum hM) hφ
    hM.isHermitian.isSelfAdjoint hUM.isHermitian.isSelfAdjoint
  simpa [φ, Unitary.conjStarAlgAut_apply] using hmap.symm

/-- Continuous functional calculus of a real diagonal matrix. -/
lemma cfc_diagonal_real (f : ℝ → ℝ) (r : ι → ℝ) :
    cfc f (Matrix.diagonal (fun i => (r i : ℂ))) =
      Matrix.diagonal (fun i => (f (r i) : ℂ)) := by
  let D : Matrix ι ι ℂ := Matrix.diagonal (fun i => (r i : ℂ))
  have hD : D.IsHermitian := by
    rw [Matrix.isHermitian_diagonal_iff]
    intro i
    simp [IsSelfAdjoint]
  have hr : ∀ i : ι, r i ∈ spectrum ℝ D := by
    intro i
    rw [spectrum.mem_iff]
    intro hu
    have hdiag : algebraMap ℝ (Matrix ι ι ℂ) (r i) - D =
        Matrix.diagonal (fun j => ((r i - r j : ℝ) : ℂ)) := by
      ext a b
      simp [D, Algebra.algebraMap_eq_smul_one, Matrix.diagonal, Matrix.one_apply]
      split_ifs <;> simp
    have hdet : (algebraMap ℝ (Matrix ι ι ℂ) (r i) - D).det = 0 := by
      rw [hdiag, Matrix.det_diagonal]
      exact Finset.prod_eq_zero (Finset.mem_univ i) (by simp)
    have hunit : IsUnit (0 : ℂ) := by
      rw [← hdet]
      exact (Matrix.isUnit_iff_isUnit_det _).mp hu
    exact not_isUnit_zero hunit
  let φ : C(spectrum ℝ D, ℝ) →⋆ₐ[ℝ] Matrix ι ι ℂ :=
    { toFun := fun g => Matrix.diagonal (fun i => (g ⟨r i, hr i⟩ : ℂ))
      map_one' := by
        ext i j
        simp [Matrix.diagonal, Matrix.one_apply]
      map_mul' := fun g₁ g₂ => by
        rw [Matrix.diagonal_mul_diagonal]
        congr 1
        ext i
        simp
      map_zero' := by
        simp [Matrix.diagonal_zero]
      map_add' := fun g₁ g₂ => by
        rw [Matrix.diagonal_add]
        congr 1
        ext i
        simp
      commutes' := fun c => by
        ext i j
        simp [Algebra.algebraMap_eq_smul_one, Matrix.diagonal, Matrix.one_apply]
      map_star' := fun g => by
        simp [Matrix.star_eq_conjTranspose, Matrix.diagonal_conjTranspose] }
  have hφ_cont : Continuous φ := by
    refine Continuous.matrix_diagonal ?_
    refine continuous_pi fun i => Complex.continuous_ofReal.comp ?_
    exact continuous_eval_const (⟨r i, hr i⟩ : spectrum ℝ D)
  have hφ_id : φ (.restrict (spectrum ℝ D) (.id ℝ)) = D := by
    ext i j
    simp [φ, D]
  have hhom : cfcHom hD.isSelfAdjoint = φ :=
    cfcHom_eq_of_continuous_of_map_id hD.isSelfAdjoint φ hφ_cont hφ_id
  have hf_cont : ContinuousOn f (spectrum ℝ D) := by
    rw [continuousOn_iff_continuous_domRestrict]
    fun_prop
  rw [cfc_apply f D hD.isSelfAdjoint hf_cont, hhom]
  rfl

theorem matLog_diagonal {d : ι → ℂ} (hd : (Matrix.diagonal d).PosDef) :
    matLog hd = Matrix.diagonal (fun i => (Real.log (d i).re : ℂ)) := by
  have hd_eq : Matrix.diagonal d = Matrix.diagonal (fun i => ((d i).re : ℂ)) := by
    ext i j
    by_cases hij : i = j
    · subst hij
      simpa using (hd.isHermitian.coe_re_apply_self i).symm
    · simp [Matrix.diagonal, hij]
  rw [matLog_eq_cfc]
  conv_lhs => rw [hd_eq]
  exact cfc_diagonal_real Real.log (fun i => (d i).re)

theorem matLog_diagonal_real {d : ι → ℝ} (hd : ∀ i, 0 < d i)
    (hd_mat : (Matrix.diagonal (fun i => (d i : ℂ))).PosDef :=
      Matrix.PosDef.diagonal fun i => Complex.zero_lt_real.mpr (hd i)) :
    matLog hd_mat = Matrix.diagonal (fun i => (Real.log (d i) : ℂ)) := by
  rw [matLog_eq_cfc]
  exact cfc_diagonal_real Real.log d

/-- Positive definiteness of the Kronecker product of two positive-definite matrices. -/
theorem kroneckerPosDef {α β : Type*} [Fintype α] [Fintype β] [DecidableEq α] [DecidableEq β]
    {A : Matrix α α ℂ} {B : Matrix β β ℂ} (hA : A.PosDef) (hB : B.PosDef) :
    (Matrix.kronecker A B).PosDef :=
  hA.kronecker hB

theorem matLog_kronecker {α β : Type*} [Fintype α] [Fintype β] [DecidableEq α] [DecidableEq β]
    {A : Matrix α α ℂ} {B : Matrix β β ℂ} (hA : A.PosDef) (hB : B.PosDef) :
    matLog (kroneckerPosDef hA hB) =
      Matrix.kronecker (matLog hA) (1 : Matrix β β ℂ) +
        Matrix.kronecker (1 : Matrix α α ℂ) (matLog hB) := by
  let U := hA.isHermitian.eigenvectorUnitary
  let V := hB.isHermitian.eigenvectorUnitary
  let lam := hA.isHermitian.eigenvalues
  let mu := hB.isHermitian.eigenvalues
  let UV : Matrix.unitaryGroup (α × β) ℂ :=
    ⟨(U : Matrix α α ℂ) ⊗ₖ (V : Matrix β β ℂ),
      Matrix.kronecker_mem_unitary U.prop V.prop⟩
  let D_A : Matrix α α ℂ := Matrix.diagonal (fun i => (lam i : ℂ))
  let D_B : Matrix β β ℂ := Matrix.diagonal (fun j => (mu j : ℂ))
  have hA_spec : A = (U : Matrix α α ℂ) * D_A * star (U : Matrix α α ℂ) := by
    simpa [U, D_A, Unitary.conjStarAlgAut_apply, Function.comp_def] using
      hA.isHermitian.spectral_theorem
  have hB_spec : B = (V : Matrix β β ℂ) * D_B * star (V : Matrix β β ℂ) := by
    simpa [V, D_B, Unitary.conjStarAlgAut_apply, Function.comp_def] using
      hB.isHermitian.spectral_theorem
  have hAB_eq : Matrix.kronecker A B =
      (UV : Matrix (α × β) (α × β) ℂ) *
        Matrix.diagonal (fun p : α × β => ((lam p.1 * mu p.2 : ℝ) : ℂ)) *
        star (UV : Matrix (α × β) (α × β) ℂ) := by
    have hD : Matrix.diagonal (fun p : α × β => ((lam p.1 * mu p.2 : ℝ) : ℂ)) = D_A ⊗ₖ D_B := by
      rw [Matrix.diagonal_kronecker_diagonal]
      congr 1
      ext p
      push_cast
      rfl
    have hstar : star (UV : Matrix (α × β) (α × β) ℂ) =
        star (U : Matrix α α ℂ) ⊗ₖ star (V : Matrix β β ℂ) := by
      simp only [UV, Matrix.star_eq_conjTranspose, Matrix.conjTranspose_kronecker]
    rw [hD, hstar]
    change A ⊗ₖ B = ((U : Matrix α α ℂ) ⊗ₖ (V : Matrix β β ℂ)) * (D_A ⊗ₖ D_B) *
      (star (U : Matrix α α ℂ) ⊗ₖ star (V : Matrix β β ℂ))
    rw [← Matrix.mul_kronecker_mul, ← Matrix.mul_kronecker_mul, ← hA_spec, ← hB_spec]
  have hpos_prod : ∀ p : α × β, 0 < lam p.1 * mu p.2 := fun p =>
    mul_pos (hA.eigenvalues_pos p.1) (hB.eigenvalues_pos p.2)
  have hD_pos : (Matrix.diagonal (fun p : α × β => ((lam p.1 * mu p.2 : ℝ) : ℂ))).PosDef :=
    Matrix.PosDef.diagonal fun p => Complex.zero_lt_real.mpr (hpos_prod p)
  have hAB_pos :
      ((UV : Matrix (α × β) (α × β) ℂ) *
        Matrix.diagonal (fun p : α × β => ((lam p.1 * mu p.2 : ℝ) : ℂ)) *
        star (UV : Matrix (α × β) (α × β) ℂ)).PosDef :=
    hAB_eq ▸ kroneckerPosDef hA hB
  have hlog_eq := matLog_conj_unitary UV hD_pos hAB_pos
  rw [matLog_congr hAB_eq (kroneckerPosDef hA hB) hAB_pos, hlog_eq,
    matLog_diagonal_real hpos_prod hD_pos]
  have hdiag_split :
      Matrix.diagonal (fun p : α × β => (Real.log (lam p.1 * mu p.2) : ℂ)) =
        Matrix.diagonal (fun i => (Real.log (lam i) : ℂ)) ⊗ₖ (1 : Matrix β β ℂ) +
          (1 : Matrix α α ℂ) ⊗ₖ Matrix.diagonal (fun j => (Real.log (mu j) : ℂ)) := by
    rw [← Matrix.diagonal_one (α := ℂ), ← Matrix.diagonal_one (α := ℂ),
      Matrix.diagonal_kronecker_diagonal, Matrix.diagonal_kronecker_diagonal,
      Matrix.diagonal_add]
    congr 1
    ext p
    rw [Real.log_mul (hA.eigenvalues_pos p.1).ne' (hB.eigenvalues_pos p.2).ne']
    push_cast
    ring
  rw [hdiag_split, Matrix.mul_add, Matrix.add_mul]
  have hstar : star (UV : Matrix (α × β) (α × β) ℂ) =
      star (U : Matrix α α ℂ) ⊗ₖ star (V : Matrix β β ℂ) := by
    simp only [UV, Matrix.star_eq_conjTranspose, Matrix.conjTranspose_kronecker]
  have hU_unit : (U : Matrix α α ℂ) * 1 * star (U : Matrix α α ℂ) = 1 := by
    rw [Matrix.mul_one, Unitary.mul_star_self_of_mem U.prop]
  have hV_unit : (V : Matrix β β ℂ) * 1 * star (V : Matrix β β ℂ) = 1 := by
    rw [Matrix.mul_one, Unitary.mul_star_self_of_mem V.prop]
  have hlogA : matLog hA =
      (U : Matrix α α ℂ) * Matrix.diagonal (fun i => (Real.log (lam i) : ℂ)) *
        star (U : Matrix α α ℂ) := rfl
  have hlogB : matLog hB =
      (V : Matrix β β ℂ) * Matrix.diagonal (fun j => (Real.log (mu j) : ℂ)) *
        star (V : Matrix β β ℂ) := rfl
  dsimp only [UV] at hstar ⊢
  rw [hstar]
  simp only [Matrix.kronecker]
  rw [← Matrix.mul_kronecker_mul, ← Matrix.mul_kronecker_mul,
    ← Matrix.mul_kronecker_mul, ← Matrix.mul_kronecker_mul,
    hU_unit, hV_unit, ← hlogA, ← hlogB]

end MatLog

section EntropyAndKlein

variable {ι : Type*} [Fintype ι] [DecidableEq ι]

/-- Von Neumann entropy `S(ρ) = -Tr(ρ log ρ)`. -/
noncomputable def vnEntropy (ρ : PosDefDensity ι) : ℝ :=
  -(ρ.M * matLog ρ.posDef).trace.re

/-- Umegaki quantum relative entropy `D(ρ ‖ σ) = Tr(ρ (log ρ - log σ))`. -/
noncomputable def relEntropy (ρ σ : PosDefDensity ι) : ℝ :=
  (ρ.M * (matLog ρ.posDef - matLog σ.posDef)).trace.re

theorem vnEntropy_eq_neg_sum_eigenvalues (ρ : PosDefDensity ι) :
    vnEntropy ρ =
      -∑ i : ι, ρ.posDef.isHermitian.eigenvalues i *
        Real.log (ρ.posDef.isHermitian.eigenvalues i) := by
  let U := ρ.posDef.isHermitian.eigenvectorUnitary
  let lam := ρ.posDef.isHermitian.eigenvalues
  have hspec : ρ.M =
      (U : Matrix ι ι ℂ) * Matrix.diagonal (fun i => (lam i : ℂ)) * star (U : Matrix ι ι ℂ) := by
    simpa [U, lam, Unitary.conjStarAlgAut_apply, Function.comp_def] using
      ρ.posDef.isHermitian.spectral_theorem
  have hlog : matLog ρ.posDef =
      (U : Matrix ι ι ℂ) * Matrix.diagonal (fun i => (Real.log (lam i) : ℂ)) *
        star (U : Matrix ι ι ℂ) := rfl
  have hmul : ρ.M * matLog ρ.posDef =
      (U : Matrix ι ι ℂ) *
        (Matrix.diagonal (fun i => (lam i : ℂ)) *
          Matrix.diagonal (fun i => (Real.log (lam i) : ℂ))) *
        star (U : Matrix ι ι ℂ) := by
    nth_rw 1 [hspec]
    rw [hlog]
    calc
      (U : Matrix ι ι ℂ) * Matrix.diagonal (fun i => (lam i : ℂ)) * star (U : Matrix ι ι ℂ) *
          ((U : Matrix ι ι ℂ) * Matrix.diagonal (fun i => (Real.log (lam i) : ℂ)) *
            star (U : Matrix ι ι ℂ))
          = (U : Matrix ι ι ℂ) * Matrix.diagonal (fun i => (lam i : ℂ)) *
              (star (U : Matrix ι ι ℂ) * (U : Matrix ι ι ℂ)) *
              Matrix.diagonal (fun i => (Real.log (lam i) : ℂ)) *
              star (U : Matrix ι ι ℂ) := by
            simp only [Matrix.mul_assoc]
      _ = _ := by
            rw [Unitary.coe_star_mul_self, Matrix.mul_one]
            simp only [Matrix.mul_assoc]
  have htr : (ρ.M * matLog ρ.posDef).trace =
      ((∑ i : ι, lam i * Real.log (lam i) : ℝ) : ℂ) := by
    rw [hmul, Matrix.trace_mul_cycle, Unitary.coe_star_mul_self,
      Matrix.one_mul, Matrix.diagonal_mul_diagonal, Matrix.trace_diagonal, Complex.ofReal_sum]
    refine Finset.sum_congr rfl fun i _ => ?_
    simp [Complex.ofReal_mul]
  unfold vnEntropy
  rw [htr, Complex.ofReal_re]

private lemma unitary_row_norm_sq_sum (W : Matrix.unitaryGroup ι ℂ) (i : ι) :
    ∑ j : ι, ‖(W : Matrix ι ι ℂ) i j‖ ^ 2 = 1 := by
  have h : ((W : Matrix ι ι ℂ) * star (W : Matrix ι ι ℂ)) i i = 1 := by
    rw [Unitary.mul_star_self_of_mem W.prop]
    simp
  have hsum : ((W : Matrix ι ι ℂ) * star (W : Matrix ι ι ℂ)) i i =
      ((∑ j : ι, ‖(W : Matrix ι ι ℂ) i j‖ ^ 2 : ℝ) : ℂ) := by
    rw [Matrix.mul_apply, Complex.ofReal_sum]
    refine Finset.sum_congr rfl fun j _ => ?_
    rw [Matrix.star_apply, RCLike.star_def (K := ℂ), RCLike.mul_conj]
    push_cast
    rfl
  have hre := congrArg Complex.re (hsum.symm.trans h)
  rw [Complex.ofReal_re, Complex.one_re] at hre
  exact hre

private lemma unitary_col_norm_sq_sum (W : Matrix.unitaryGroup ι ℂ) (j : ι) :
    ∑ i : ι, ‖(W : Matrix ι ι ℂ) i j‖ ^ 2 = 1 := by
  have h : (star (W : Matrix ι ι ℂ) * (W : Matrix ι ι ℂ)) j j = 1 := by
    rw [Unitary.coe_star_mul_self]
    simp
  have hsum : (star (W : Matrix ι ι ℂ) * (W : Matrix ι ι ℂ)) j j =
      ((∑ i : ι, ‖(W : Matrix ι ι ℂ) i j‖ ^ 2 : ℝ) : ℂ) := by
    rw [Matrix.mul_apply, Complex.ofReal_sum]
    refine Finset.sum_congr rfl fun i _ => ?_
    rw [Matrix.star_apply, RCLike.star_def (K := ℂ), RCLike.conj_mul]
    push_cast
    rfl
  have hre := congrArg Complex.re (hsum.symm.trans h)
  rw [Complex.ofReal_re, Complex.one_re] at hre
  exact hre

private lemma trace_mul_matLog_eq (ρ σ : PosDefDensity ι) :
    let W : Matrix.unitaryGroup ι ℂ :=
      star ρ.posDef.isHermitian.eigenvectorUnitary * σ.posDef.isHermitian.eigenvectorUnitary
    (ρ.M * matLog σ.posDef).trace.re =
      ∑ i : ι, ∑ j : ι,
        ‖(W : Matrix ι ι ℂ) i j‖ ^ 2 *
          ρ.posDef.isHermitian.eigenvalues i *
          Real.log (σ.posDef.isHermitian.eigenvalues j) := by
  intro W
  let U := ρ.posDef.isHermitian.eigenvectorUnitary
  let V := σ.posDef.isHermitian.eigenvectorUnitary
  let lam := ρ.posDef.isHermitian.eigenvalues
  let mu := σ.posDef.isHermitian.eigenvalues
  have hV_eq : (V : Matrix ι ι ℂ) = (U : Matrix ι ι ℂ) * (W : Matrix ι ι ℂ) := by
    dsimp [W, U, V]
    rw [← Matrix.mul_assoc, Unitary.mul_star_self_of_mem U.prop, Matrix.one_mul]
  have hV_star : star (V : Matrix ι ι ℂ) =
      star (W : Matrix ι ι ℂ) * star (U : Matrix ι ι ℂ) := by
    rw [hV_eq, star_mul]
  have hspec : ρ.M =
      (U : Matrix ι ι ℂ) * Matrix.diagonal (fun i => (lam i : ℂ)) * star (U : Matrix ι ι ℂ) := by
    simpa [U, lam, Unitary.conjStarAlgAut_apply, Function.comp_def] using
      ρ.posDef.isHermitian.spectral_theorem
  have hlog : matLog σ.posDef =
      (V : Matrix ι ι ℂ) * Matrix.diagonal (fun j => (Real.log (mu j) : ℂ)) *
        star (V : Matrix ι ι ℂ) := rfl
  have hmul : ρ.M * matLog σ.posDef =
      (U : Matrix ι ι ℂ) *
        (Matrix.diagonal (fun i => (lam i : ℂ)) * (W : Matrix ι ι ℂ) *
          (Matrix.diagonal (fun j => (Real.log (mu j) : ℂ)) * star (W : Matrix ι ι ℂ))) *
        star (U : Matrix ι ι ℂ) := by
    rw [hspec, hlog, hV_star, hV_eq]
    calc
      (U : Matrix ι ι ℂ) * Matrix.diagonal (fun i => (lam i : ℂ)) * star (U : Matrix ι ι ℂ) *
          ((U : Matrix ι ι ℂ) * (W : Matrix ι ι ℂ) *
            Matrix.diagonal (fun j => (Real.log (mu j) : ℂ)) *
            (star (W : Matrix ι ι ℂ) * star (U : Matrix ι ι ℂ)))
          = (U : Matrix ι ι ℂ) * Matrix.diagonal (fun i => (lam i : ℂ)) *
              (star (U : Matrix ι ι ℂ) * (U : Matrix ι ι ℂ)) *
              (W : Matrix ι ι ℂ) * Matrix.diagonal (fun j => (Real.log (mu j) : ℂ)) *
              star (W : Matrix ι ι ℂ) * star (U : Matrix ι ι ℂ) := by
            simp only [Matrix.mul_assoc]
      _ = _ := by
            rw [Unitary.coe_star_mul_self, Matrix.mul_one]
            simp only [Matrix.mul_assoc]
  have htr : (ρ.M * matLog σ.posDef).trace =
      ((∑ i : ι, ∑ j : ι, ‖(W : Matrix ι ι ℂ) i j‖ ^ 2 * lam i * Real.log (mu j) : ℝ) : ℂ) := by
    rw [hmul, Matrix.trace_mul_cycle, Unitary.coe_star_mul_self, Matrix.one_mul, Matrix.trace]
    simp only [Matrix.diag]
    have hsum_ij : ∑ i : ι, (Matrix.diagonal (fun i => (lam i : ℂ)) * (W : Matrix ι ι ℂ) *
        (Matrix.diagonal (fun j => (Real.log (mu j) : ℂ)) * star (W : Matrix ι ι ℂ))) i i =
        ∑ i : ι, ∑ j : ι,
          (Matrix.diagonal (fun i => (lam i : ℂ)) * (W : Matrix ι ι ℂ)) i j *
          (Matrix.diagonal (fun j => (Real.log (mu j) : ℂ)) * star (W : Matrix ι ι ℂ)) j i := by
      refine Finset.sum_congr rfl fun i _ => ?_
      rw [Matrix.mul_apply]
    rw [hsum_ij, Complex.ofReal_sum]
    refine Finset.sum_congr rfl fun i _ => ?_
    rw [Complex.ofReal_sum]
    refine Finset.sum_congr rfl fun j _ => ?_
    rw [Matrix.diagonal_mul, Matrix.diagonal_mul, Matrix.star_apply]
    have hnorm : (W : Matrix ι ι ℂ) i j * star ((W : Matrix ι ι ℂ) i j) =
        ((‖(W : Matrix ι ι ℂ) i j‖ ^ 2 : ℝ) : ℂ) := by
      rw [RCLike.star_def (K := ℂ), RCLike.mul_conj]
      push_cast
      rfl
    calc
      (lam i : ℂ) * (W : Matrix ι ι ℂ) i j * ((Real.log (mu j) : ℂ) * star ((W : Matrix ι ι ℂ) i j))
          = ((W : Matrix ι ι ℂ) i j * star ((W : Matrix ι ι ℂ) i j)) *
              (lam i : ℂ) * (Real.log (mu j) : ℂ) := by ring
      _ = ((‖(W : Matrix ι ι ℂ) i j‖ ^ 2 * lam i * Real.log (mu j) : ℝ) : ℂ) := by
            rw [hnorm]
            push_cast
            rfl
  rw [htr, Complex.ofReal_re]

private lemma relEntropy_double_sum (ρ σ : PosDefDensity ι) :
    let W : Matrix.unitaryGroup ι ℂ :=
      star ρ.posDef.isHermitian.eigenvectorUnitary * σ.posDef.isHermitian.eigenvectorUnitary
    let lam := ρ.posDef.isHermitian.eigenvalues
    let mu := σ.posDef.isHermitian.eigenvalues
    relEntropy ρ σ =
      ∑ i : ι, ∑ j : ι,
        ‖(W : Matrix ι ι ℂ) i j‖ ^ 2 *
          (mu j * ((lam i / mu j) * Real.log (lam i / mu j) - (lam i / mu j) + 1)) := by
  intro W lam mu
  have hvn : (ρ.M * matLog ρ.posDef).trace.re = ∑ i : ι, lam i * Real.log (lam i) := by
    have h := vnEntropy_eq_neg_sum_eigenvalues ρ
    unfold vnEntropy at h
    linarith
  have hcross := trace_mul_matLog_eq ρ σ
  have hrel : relEntropy ρ σ =
      (∑ i : ι, lam i * Real.log (lam i)) -
        ∑ i : ι, ∑ j : ι, ‖(W : Matrix ι ι ℂ) i j‖ ^ 2 * lam i * Real.log (mu j) := by
    unfold relEntropy
    rw [Matrix.mul_sub, Matrix.trace_sub, Complex.sub_re, hvn, hcross]
  have hsum_lam : ∑ i : ι, ∑ j : ι, ‖(W : Matrix ι ι ℂ) i j‖ ^ 2 * lam i = 1 := by
    calc
      ∑ i : ι, ∑ j : ι, ‖(W : Matrix ι ι ℂ) i j‖ ^ 2 * lam i
          = ∑ i : ι, (∑ j : ι, ‖(W : Matrix ι ι ℂ) i j‖ ^ 2) * lam i := by
            refine Finset.sum_congr rfl fun i _ => ?_
            rw [← Finset.sum_mul]
      _ = ∑ i : ι, lam i := by
            refine Finset.sum_congr rfl fun i _ => ?_
            rw [unitary_row_norm_sq_sum W i, one_mul]
      _ = 1 := ρ.sum_eigenvalues
  have hsum_mu : ∑ i : ι, ∑ j : ι, ‖(W : Matrix ι ι ℂ) i j‖ ^ 2 * mu j = 1 := by
    rw [Finset.sum_comm]
    calc
      ∑ j : ι, ∑ i : ι, ‖(W : Matrix ι ι ℂ) i j‖ ^ 2 * mu j
          = ∑ j : ι, (∑ i : ι, ‖(W : Matrix ι ι ℂ) i j‖ ^ 2) * mu j := by
            refine Finset.sum_congr rfl fun j _ => ?_
            rw [← Finset.sum_mul]
      _ = ∑ j : ι, mu j := by
            refine Finset.sum_congr rfl fun j _ => ?_
            rw [unitary_col_norm_sq_sum W j, one_mul]
      _ = 1 := σ.sum_eigenvalues
  have hdiag_expand : ∑ i : ι, lam i * Real.log (lam i) =
      ∑ i : ι, ∑ j : ι, ‖(W : Matrix ι ι ℂ) i j‖ ^ 2 * lam i * Real.log (lam i) := by
    refine Finset.sum_congr rfl fun i _ => ?_
    calc
      lam i * Real.log (lam i)
          = (∑ j : ι, ‖(W : Matrix ι ι ℂ) i j‖ ^ 2) * (lam i * Real.log (lam i)) := by
            rw [unitary_row_norm_sq_sum W i, one_mul]
      _ = ∑ j : ι, ‖(W : Matrix ι ι ℂ) i j‖ ^ 2 * lam i * Real.log (lam i) := by
            rw [Finset.sum_mul]
            refine Finset.sum_congr rfl fun j _ => by ring
  rw [hrel, hdiag_expand, ← Finset.sum_sub_distrib]
  have hzero : 0 = ∑ i : ι, ∑ j : ι, ‖(W : Matrix ι ι ℂ) i j‖ ^ 2 * (mu j - lam i) := by
    have hsub : ∑ i : ι, ∑ j : ι, ‖(W : Matrix ι ι ℂ) i j‖ ^ 2 * (mu j - lam i) =
        (∑ i : ι, ∑ j : ι, ‖(W : Matrix ι ι ℂ) i j‖ ^ 2 * mu j) -
          (∑ i : ι, ∑ j : ι, ‖(W : Matrix ι ι ℂ) i j‖ ^ 2 * lam i) := by
      simp_rw [mul_sub, Finset.sum_sub_distrib]
    rw [hsub, hsum_mu, hsum_lam, sub_self]
  calc
    (∑ i : ι, (∑ j : ι, ‖(W : Matrix ι ι ℂ) i j‖ ^ 2 * lam i * Real.log (lam i) -
        ∑ j : ι, ‖(W : Matrix ι ι ℂ) i j‖ ^ 2 * lam i * Real.log (mu j)))
        = (∑ i : ι, ∑ j : ι, ‖(W : Matrix ι ι ℂ) i j‖ ^ 2 * lam i *
            (Real.log (lam i) - Real.log (mu j))) +
            ∑ i : ι, ∑ j : ι, ‖(W : Matrix ι ι ℂ) i j‖ ^ 2 * (mu j - lam i) := by
          rw [← hzero, add_zero]
          refine Finset.sum_congr rfl fun i _ => ?_
          rw [← Finset.sum_sub_distrib]
          refine Finset.sum_congr rfl fun j _ => by ring
    _ = ∑ i : ι, ∑ j : ι, ‖(W : Matrix ι ι ℂ) i j‖ ^ 2 *
          (mu j * ((lam i / mu j) * Real.log (lam i / mu j) - (lam i / mu j) + 1)) := by
          rw [← Finset.sum_add_distrib]
          refine Finset.sum_congr rfl fun i _ => ?_
          rw [← Finset.sum_add_distrib]
          refine Finset.sum_congr rfl fun j _ => ?_
          have hlam : 0 < lam i := ρ.eigenvalues_pos i
          have hmu : 0 < mu j := σ.eigenvalues_pos j
          rw [Real.log_div hlam.ne' hmu.ne']
          field_simp [hmu.ne']
          ring

/-- **Klein's inequality**: quantum relative entropy between positive-definite density matrices
is non-negative. -/
theorem klein_inequality (ρ σ : PosDefDensity ι) : 0 ≤ relEntropy ρ σ := by
  rw [relEntropy_double_sum]
  refine Finset.sum_nonneg fun i _ => Finset.sum_nonneg fun j _ => ?_
  have hlam : 0 < ρ.posDef.isHermitian.eigenvalues i := ρ.eigenvalues_pos i
  have hmu : 0 < σ.posDef.isHermitian.eigenvalues j := σ.eigenvalues_pos j
  have hdiv : 0 ≤ ρ.posDef.isHermitian.eigenvalues i / σ.posDef.isHermitian.eigenvalues j :=
    (div_pos hlam hmu).le
  have hgibbs :
      0 ≤ (ρ.posDef.isHermitian.eigenvalues i / σ.posDef.isHermitian.eigenvalues j) *
          Real.log (ρ.posDef.isHermitian.eigenvalues i / σ.posDef.isHermitian.eigenvalues j) -
        (ρ.posDef.isHermitian.eigenvalues i / σ.posDef.isHermitian.eigenvalues j) + 1 := by
    linarith [Real.self_sub_one_le_mul_log hdiv]
  exact mul_nonneg (sq_nonneg _) (mul_nonneg hmu.le hgibbs)

theorem relEntropy_nonneg (ρ σ : PosDefDensity ι) : 0 ≤ relEntropy ρ σ :=
  klein_inequality ρ σ

theorem relEntropy_eq_zero_iff (ρ σ : PosDefDensity ι) :
    relEntropy ρ σ = 0 ↔ ρ.M = σ.M := by
  constructor
  · intro hzero
    rw [relEntropy_double_sum] at hzero
    let U := ρ.posDef.isHermitian.eigenvectorUnitary
    let V := σ.posDef.isHermitian.eigenvectorUnitary
    let W : Matrix.unitaryGroup ι ℂ := star U * V
    let lam := ρ.posDef.isHermitian.eigenvalues
    let mu := σ.posDef.isHermitian.eigenvalues
    have hterm_nonneg : ∀ i j : ι,
        0 ≤ ‖(W : Matrix ι ι ℂ) i j‖ ^ 2 *
          (mu j * ((lam i / mu j) * Real.log (lam i / mu j) - (lam i / mu j) + 1)) := by
      intro i j
      have hlam : 0 < lam i := ρ.eigenvalues_pos i
      have hmu : 0 < mu j := σ.eigenvalues_pos j
      have hgibbs : 0 ≤ (lam i / mu j) * Real.log (lam i / mu j) - (lam i / mu j) + 1 := by
        linarith [Real.self_sub_one_le_mul_log (div_pos hlam hmu).le]
      exact mul_nonneg (sq_nonneg _) (mul_nonneg hmu.le hgibbs)
    have hrow_zero : ∀ i ∈ Finset.univ,
        ∑ j : ι, ‖(W : Matrix ι ι ℂ) i j‖ ^ 2 *
          (mu j * ((lam i / mu j) * Real.log (lam i / mu j) - (lam i / mu j) + 1)) = 0 :=
      (Finset.sum_eq_zero_iff_of_nonneg fun i _ =>
        Finset.sum_nonneg fun j _ => hterm_nonneg i j).mp hzero
    have hpair_zero : ∀ i j : ι,
        ‖(W : Matrix ι ι ℂ) i j‖ ^ 2 *
          (mu j * ((lam i / mu j) * Real.log (lam i / mu j) - (lam i / mu j) + 1)) = 0 := by
      intro i j
      exact (Finset.sum_eq_zero_iff_of_nonneg fun k _ => hterm_nonneg i k).mp
        (hrow_zero i (Finset.mem_univ i)) j (Finset.mem_univ j)
    have hcomm_entry : ∀ i j : ι, (W : Matrix ι ι ℂ) i j = 0 ∨ lam i = mu j := by
      intro i j
      rcases mul_eq_zero.mp (hpair_zero i j) with hw | hg
      · left
        exact norm_eq_zero.mp (sq_eq_zero_iff.mp hw)
      · right
        have hmu : 0 < mu j := σ.eigenvalues_pos j
        have hlam : 0 < lam i := ρ.eigenvalues_pos i
        have hg0 : (lam i / mu j) * Real.log (lam i / mu j) - (lam i / mu j) + 1 = 0 :=
          (mul_eq_zero.mp hg).resolve_left hmu.ne'
        have hratio : lam i / mu j = 1 := by
          by_contra hne
          have hlt := Real.self_sub_one_lt_mul_log (div_pos hlam hmu).le hne
          linarith
        exact (div_eq_one_iff_eq hmu.ne').mp hratio
    have hcomm : Matrix.diagonal (fun i => (lam i : ℂ)) * (W : Matrix ι ι ℂ) =
        (W : Matrix ι ι ℂ) * Matrix.diagonal (fun j => (mu j : ℂ)) := by
      ext i j
      simp only [Matrix.diagonal_mul, Matrix.mul_diagonal]
      rcases hcomm_entry i j with hw | heq
      · simp [hw]
      · simp [heq, mul_comm]
    have hV_eq : (V : Matrix ι ι ℂ) = (U : Matrix ι ι ℂ) * (W : Matrix ι ι ℂ) := by
      dsimp [W, U, V]
      rw [← Matrix.mul_assoc, Unitary.mul_star_self_of_mem U.prop, Matrix.one_mul]
    have hspec_rho : ρ.M =
        (U : Matrix ι ι ℂ) * Matrix.diagonal (fun i => (lam i : ℂ)) * star (U : Matrix ι ι ℂ) := by
      simpa [U, lam, Unitary.conjStarAlgAut_apply, Function.comp_def] using
        ρ.posDef.isHermitian.spectral_theorem
    have hspec_sigma : σ.M =
        (V : Matrix ι ι ℂ) * Matrix.diagonal (fun j => (mu j : ℂ)) * star (V : Matrix ι ι ℂ) := by
      simpa [V, mu, Unitary.conjStarAlgAut_apply, Function.comp_def] using
        σ.posDef.isHermitian.spectral_theorem
    rw [hspec_rho, hspec_sigma, hV_eq, star_mul]
    calc
      (U : Matrix ι ι ℂ) * Matrix.diagonal (fun i => (lam i : ℂ)) * star (U : Matrix ι ι ℂ)
          = (U : Matrix ι ι ℂ) *
              (Matrix.diagonal (fun i => (lam i : ℂ)) *
                ((W : Matrix ι ι ℂ) * star (W : Matrix ι ι ℂ))) *
              star (U : Matrix ι ι ℂ) := by
            rw [Unitary.mul_star_self_of_mem W.prop, Matrix.mul_one]
      _ = (U : Matrix ι ι ℂ) * (W : Matrix ι ι ℂ) *
            Matrix.diagonal (fun j => (mu j : ℂ)) *
            (star (W : Matrix ι ι ℂ) * star (U : Matrix ι ι ℂ)) := by
            rw [← Matrix.mul_assoc (Matrix.diagonal _), hcomm]
            simp only [Matrix.mul_assoc]
  · intro hM
    unfold relEntropy
    rw [matLog_congr hM ρ.posDef σ.posDef, sub_self, Matrix.mul_zero, Matrix.trace_zero,
      Complex.zero_re]

end EntropyAndKlein

section VonNeumannProperties

variable {ι : Type*} [Fintype ι] [DecidableEq ι]

theorem vnEntropy_nonneg (ρ : PosDefDensity ι) : 0 ≤ vnEntropy ρ := by
  rw [vnEntropy_eq_neg_sum_eigenvalues]
  refine neg_nonneg.mpr (Finset.sum_nonpos fun i _ => ?_)
  have hpos := ρ.eigenvalues_pos i
  have hle := ρ.eigenvalues_le_one i
  exact mul_nonpos_of_nonneg_of_nonpos hpos.le (Real.log_nonpos hpos.le hle)

theorem relEntropy_maxMixed [Nonempty ι] (ρ : PosDefDensity ι) :
    relEntropy ρ (maxMixed ι) = Real.log (Fintype.card ι) - vnEntropy ρ := by
  let n : ℝ := Fintype.card ι
  have hn : 0 < n := by positivity
  have hlog : matLog (maxMixed ι).posDef =
      ((-Real.log n : ℝ) : ℂ) • (1 : Matrix ι ι ℂ) := by
    have hdiag_eq : (maxMixed ι).M = Matrix.diagonal (fun _ : ι => ((n⁻¹ : ℝ) : ℂ)) := by
      ext i j
      simp [maxMixed, n, Matrix.diagonal, Matrix.one_apply]
    have hpos : ∀ _ : ι, (0 : ℝ) < n⁻¹ := fun _ => inv_pos.mpr hn
    have hcongr := matLog_congr hdiag_eq (maxMixed ι).posDef
      (Matrix.PosDef.diagonal fun _ => Complex.zero_lt_real.mpr (inv_pos.mpr hn))
    rw [hcongr, matLog_diagonal_real hpos]
    ext i j
    by_cases hij : i = j <;> simp [hij, Real.log_inv]
  unfold relEntropy vnEntropy
  rw [hlog, Matrix.mul_sub, Matrix.mul_smul, Matrix.mul_one, Matrix.trace_sub,
    Matrix.trace_smul, ρ.trace_one, smul_eq_mul, mul_one, Complex.sub_re,
    Complex.ofReal_re]
  ring

theorem vnEntropy_le_log_card [Nonempty ι] (ρ : PosDefDensity ι) :
    vnEntropy ρ ≤ Real.log (Fintype.card ι) := by
  have h := relEntropy_nonneg ρ (maxMixed ι)
  rw [relEntropy_maxMixed] at h
  linarith

theorem vnEntropy_maxMixed [Nonempty ι] :
    vnEntropy (maxMixed ι) = Real.log (Fintype.card ι) := by
  have h := relEntropy_maxMixed (maxMixed ι)
  rw [(relEntropy_eq_zero_iff (maxMixed ι) (maxMixed ι)).mpr rfl] at h
  linarith

theorem vnEntropy_unitary_invariant (U : Matrix.unitaryGroup ι ℂ) (ρ : PosDefDensity ι) :
    vnEntropy (conjUnitary U ρ) = vnEntropy ρ := by
  unfold vnEntropy
  have hconj : (conjUnitary U ρ).M = (U : Matrix ι ι ℂ) * ρ.M * star (U : Matrix ι ι ℂ) := rfl
  have hlog : matLog (conjUnitary U ρ).posDef =
      (U : Matrix ι ι ℂ) * matLog ρ.posDef * star (U : Matrix ι ι ℂ) :=
    matLog_conj_unitary U ρ.posDef (conjUnitary U ρ).posDef
  have hmul : (conjUnitary U ρ).M * matLog (conjUnitary U ρ).posDef =
      (U : Matrix ι ι ℂ) * (ρ.M * matLog ρ.posDef) * star (U : Matrix ι ι ℂ) := by
    nth_rw 1 [hconj]
    rw [hlog]
    calc
      (U : Matrix ι ι ℂ) * ρ.M * star (U : Matrix ι ι ℂ) *
          ((U : Matrix ι ι ℂ) * matLog ρ.posDef * star (U : Matrix ι ι ℂ))
          = (U : Matrix ι ι ℂ) * ρ.M * (star (U : Matrix ι ι ℂ) * (U : Matrix ι ι ℂ)) *
              matLog ρ.posDef * star (U : Matrix ι ι ℂ) := by
            simp only [Matrix.mul_assoc]
      _ = _ := by
            rw [Unitary.coe_star_mul_self, Matrix.mul_one]
            simp only [Matrix.mul_assoc]
  rw [hmul, Matrix.trace_mul_cycle, Unitary.coe_star_mul_self, Matrix.one_mul]

end VonNeumannProperties

section PartialTraceAndSubadditivity

variable {α β : Type*}

/-- Underlying matrix partial trace over the second factor `β`. -/
def partialTraceRMat [Fintype β] (M : Matrix (α × β) (α × β) ℂ) : Matrix α α ℂ :=
  Matrix.of fun i j => ∑ b : β, M (i, b) (j, b)

/-- Underlying matrix partial trace over the first factor `α`. -/
def partialTraceLMat [Fintype α] (M : Matrix (α × β) (α × β) ℂ) : Matrix β β ℂ :=
  Matrix.of fun i j => ∑ a : α, M (a, i) (a, j)

private lemma partialTraceRMat_eq_sum [Fintype β] (M : Matrix (α × β) (α × β) ℂ) :
    partialTraceRMat M = ∑ b : β, M.submatrix (fun i => (i, b)) (fun j => (j, b)) := by
  ext i j
  simp [partialTraceRMat, Matrix.sum_apply]

private lemma partialTraceLMat_eq_sum [Fintype α] (M : Matrix (α × β) (α × β) ℂ) :
    partialTraceLMat M = ∑ a : α, M.submatrix (fun i => (a, i)) (fun j => (a, j)) := by
  ext i j
  simp [partialTraceLMat, Matrix.sum_apply]

variable [Fintype α] [Fintype β] [DecidableEq α] [DecidableEq β]

/-- Partial trace over the right subsystem `β`, returning a positive-definite density matrix on `α`. -/
def matPartialTraceR (ρ : PosDefDensity (α × β)) : PosDefDensity α where
  M := partialTraceRMat ρ.M
  posDef := by
    obtain ⟨_, b₀⟩ := ρ.nonempty
    rw [partialTraceRMat_eq_sum]
    refine Matrix.posDef_sum ⟨b₀, Finset.mem_univ b₀⟩ fun b _ => ?_
    exact ρ.posDef.submatrix fun i j h => (Prod.ext_iff.mp h).1
  trace_one := by
    have htr : (partialTraceRMat ρ.M).trace = ρ.M.trace := by
      simp [Matrix.trace, partialTraceRMat, Fintype.sum_prod_type]
    rw [htr, ρ.trace_one]

/-- Partial trace over the left subsystem `α`, returning a positive-definite density matrix on `β`. -/
def matPartialTraceL (ρ : PosDefDensity (α × β)) : PosDefDensity β where
  M := partialTraceLMat ρ.M
  posDef := by
    obtain ⟨a₀, _⟩ := ρ.nonempty
    rw [partialTraceLMat_eq_sum]
    refine Matrix.posDef_sum ⟨a₀, Finset.mem_univ a₀⟩ fun a _ => ?_
    exact ρ.posDef.submatrix fun i j h => (Prod.ext_iff.mp h).2
  trace_one := by
    have htr : (partialTraceLMat ρ.M).trace = ρ.M.trace := by
      simp only [Matrix.trace, Matrix.diag, partialTraceLMat, Matrix.of_apply]
      rw [Finset.sum_comm]
      exact (Fintype.sum_prod_type (fun p : α × β => ρ.M p p)).symm
    rw [htr, ρ.trace_one]

/-- Product density matrix `ρ_A ⊗ ρ_B` on `α × β`. -/
def kroneckerDensity (ρ_A : PosDefDensity α) (ρ_B : PosDefDensity β) :
    PosDefDensity (α × β) where
  M := Matrix.kronecker ρ_A.M ρ_B.M
  posDef := kroneckerPosDef ρ_A.posDef ρ_B.posDef
  trace_one := by
    rw [Matrix.kronecker, Matrix.trace_kronecker, ρ_A.trace_one, ρ_B.trace_one, mul_one]

omit [DecidableEq α] in
private lemma trace_mul_kronecker_one (M : Matrix (α × β) (α × β) ℂ) (X : Matrix α α ℂ) :
    (M * Matrix.kronecker X (1 : Matrix β β ℂ)).trace = (partialTraceRMat M * X).trace := by
  simp only [Matrix.trace, Matrix.diag, Matrix.mul_apply, Fintype.sum_prod_type,
    Matrix.kronecker, Matrix.kronecker_apply, Matrix.one_apply, partialTraceRMat, Matrix.of_apply]
  calc
    ∑ a : α, ∑ b : β, ∑ a' : α, ∑ b' : β, M (a, b) (a', b') * (X a' a * (if b' = b then 1 else 0))
        = ∑ a : α, ∑ b : β, ∑ a' : α, M (a, b) (a', b) * X a' a := by
          refine Finset.sum_congr rfl fun a _ => Finset.sum_congr rfl fun b _ =>
            Finset.sum_congr rfl fun a' _ => ?_
          simp
    _ = ∑ a : α, ∑ a' : α, (∑ b : β, M (a, b) (a', b)) * X a' a := by
          refine Finset.sum_congr rfl fun a _ => ?_
          rw [Finset.sum_comm]
          refine Finset.sum_congr rfl fun a' _ => ?_
          rw [Finset.sum_mul]

omit [DecidableEq β] in
private lemma trace_mul_one_kronecker (M : Matrix (α × β) (α × β) ℂ) (Y : Matrix β β ℂ) :
    (M * Matrix.kronecker (1 : Matrix α α ℂ) Y).trace = (partialTraceLMat M * Y).trace := by
  simp only [Matrix.trace, Matrix.diag, Matrix.mul_apply, Fintype.sum_prod_type,
    Matrix.kronecker, Matrix.kronecker_apply, Matrix.one_apply, partialTraceLMat, Matrix.of_apply]
  calc
    ∑ a : α, ∑ b : β, ∑ a' : α, ∑ b' : β, M (a, b) (a', b') * ((if a' = a then 1 else 0) * Y b' b)
        = ∑ a : α, ∑ b : β, ∑ b' : β, M (a, b) (a, b') * Y b' b := by
          refine Finset.sum_congr rfl fun a _ => Finset.sum_congr rfl fun b _ => ?_
          simp
    _ = ∑ b : β, ∑ b' : β, (∑ a : α, M (a, b) (a, b')) * Y b' b := by
          rw [Finset.sum_comm]
          refine Finset.sum_congr rfl fun b _ => ?_
          rw [Finset.sum_comm]
          refine Finset.sum_congr rfl fun b' _ => ?_
          rw [Finset.sum_mul]

/-- Quantum mutual information `I(A : B) = S(ρ_A) + S(ρ_B) - S(ρ_AB)`. -/
noncomputable def mutualInfo (ρ_AB : PosDefDensity (α × β)) : ℝ :=
  vnEntropy (matPartialTraceR ρ_AB) + vnEntropy (matPartialTraceL ρ_AB) - vnEntropy ρ_AB

theorem mutualInfo_eq_relEntropy (ρ_AB : PosDefDensity (α × β)) :
    mutualInfo ρ_AB =
      relEntropy ρ_AB (kroneckerDensity (matPartialTraceR ρ_AB) (matPartialTraceL ρ_AB)) := by
  let ρ_A := matPartialTraceR ρ_AB
  let ρ_B := matPartialTraceL ρ_AB
  have hlog : matLog (kroneckerDensity ρ_A ρ_B).posDef =
      Matrix.kronecker (matLog ρ_A.posDef) (1 : Matrix β β ℂ) +
        Matrix.kronecker (1 : Matrix α α ℂ) (matLog ρ_B.posDef) :=
    matLog_kronecker ρ_A.posDef ρ_B.posDef
  have htrA : (ρ_AB.M * Matrix.kronecker (matLog ρ_A.posDef) (1 : Matrix β β ℂ)).trace =
      (ρ_A.M * matLog ρ_A.posDef).trace :=
    trace_mul_kronecker_one ρ_AB.M (matLog ρ_A.posDef)
  have htrB : (ρ_AB.M * Matrix.kronecker (1 : Matrix α α ℂ) (matLog ρ_B.posDef)).trace =
      (ρ_B.M * matLog ρ_B.posDef).trace :=
    trace_mul_one_kronecker ρ_AB.M (matLog ρ_B.posDef)
  unfold mutualInfo relEntropy vnEntropy
  rw [hlog, Matrix.mul_sub, Matrix.mul_add, Matrix.trace_sub, Matrix.trace_add,
    htrA, htrB, Complex.sub_re, Complex.add_re]
  ring

theorem mutualInfo_nonneg (ρ_AB : PosDefDensity (α × β)) : 0 ≤ mutualInfo ρ_AB := by
  rw [mutualInfo_eq_relEntropy]
  exact relEntropy_nonneg _ _

theorem vnEntropy_subadditivity (ρ_AB : PosDefDensity (α × β)) :
    vnEntropy ρ_AB ≤ vnEntropy (matPartialTraceR ρ_AB) + vnEntropy (matPartialTraceL ρ_AB) := by
  have h := mutualInfo_nonneg ρ_AB
  unfold mutualInfo at h
  linarith

theorem mutualInfo_eq_zero_iff (ρ_AB : PosDefDensity (α × β)) :
    mutualInfo ρ_AB = 0 ↔
      ρ_AB.M = (kroneckerDensity (matPartialTraceR ρ_AB) (matPartialTraceL ρ_AB)).M := by
  rw [mutualInfo_eq_relEntropy]
  exact relEntropy_eq_zero_iff _ _

end PartialTraceAndSubadditivity

end DotProduct.QuantumInfo
