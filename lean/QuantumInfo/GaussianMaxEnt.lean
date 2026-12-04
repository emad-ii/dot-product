import QuantumInfo.Basic
import QuantumInfo.RelativeEntropy
import QuantumInfo.BosonicEntropy

/-!
# Quantum Gibbs Maximum Entropy, Diagonal Pinching, and Bosonic Thermal MaxEnt

This file formalizes three complementary maximum-entropy principles in quantum information:

1. **Finite-dimensional Quantum Gibbs MaxEnt**:
   - Spectral matrix exponential `matExp` for Hermitian matrices, with `matExp_isHermitian`,
     `matExp_posDef`, and `matLog_matExp`.
   - Partition function `gibbsPartition` and thermal Gibbs state `gibbsDensity`, with
     `matLog_gibbsDensity`.
   - Free-energy / relative-entropy identity `free_energy_eq_relEntropy`, variational Gibbs
     maximum-entropy theorem `quantum_gibbs_maxent`, and fixed-energy maximum-entropy
     characterization `quantum_maxent_fixed_energy`.
2. **Diagonal Pinching Increases von Neumann Entropy**:
   - `diagDensity` and `vnEntropy_le_diag_entropy` (with equality iff `ρ` is already diagonal),
     proved directly from `relEntropy ρ (diagDensity ρ) ≥ 0`.
3. **Infinite-Dimensional Bosonic Oscillator Thermal MaxEnt on `ℕ`**:
   - Thermal Bose-Einstein / geometric distribution `thermalOscillatorDist` with total mass `1`,
     mean occupation `nbar`, and Shannon entropy `bosonicEntropy (nbar + 1 / 2)`.
   - `bosonic_gaussian_maxent`: among all probability distributions on `ℕ` with mean `nbar` and
     summable entropy, `thermalOscillatorDist` uniquely maximizes `shannonEntropyNat`.
-/

namespace DotProduct.QuantumInfo

open Matrix Unitary
open scoped ComplexOrder

section QuantumGibbsMaxEnt

variable {ι : Type*} [Fintype ι] [DecidableEq ι]

/-- Spectral matrix exponential of a Hermitian matrix `H : Matrix ι ι ℂ`. -/
noncomputable def matExp {H : Matrix ι ι ℂ} (hH : H.IsHermitian) : Matrix ι ι ℂ :=
  let U : Matrix ι ι ℂ := hH.eigenvectorUnitary
  U * Matrix.diagonal (fun i => (Real.exp (hH.eigenvalues i) : ℂ)) * star U

theorem matExp_eq_cfc {H : Matrix ι ι ℂ} (hH : H.IsHermitian) :
    matExp hH = cfc Real.exp H := by
  rw [hH.cfc_eq]
  simp [matExp, Matrix.IsHermitian.cfc, Unitary.conjStarAlgAut_apply, Function.comp_def]

theorem matExp_congr {A B : Matrix ι ι ℂ} (hAB : A = B) (hA : A.IsHermitian)
    (hB : B.IsHermitian) :
    matExp hA = matExp hB := by
  subst hAB
  rfl

theorem matExp_posDef {H : Matrix ι ι ℂ} (hH : H.IsHermitian) :
    (matExp hH).PosDef := by
  let U := hH.eigenvectorUnitary
  have hD : (Matrix.diagonal (fun i => (Real.exp (hH.eigenvalues i) : ℂ))).PosDef :=
    Matrix.PosDef.diagonal fun i => Complex.zero_lt_real.mpr (Real.exp_pos _)
  exact posDef_conj_unitary U hD

theorem matExp_isHermitian {H : Matrix ι ι ℂ} (hH : H.IsHermitian) :
    (matExp hH).IsHermitian :=
  (matExp_posDef hH).isHermitian

theorem matLog_matExp {H : Matrix ι ι ℂ} (hH : H.IsHermitian) :
    matLog (matExp_posDef hH) = H := by
  let U := hH.eigenvectorUnitary
  have hpos : ∀ i : ι, (0 : ℝ) < Real.exp (hH.eigenvalues i) := fun i => Real.exp_pos _
  have hD : (Matrix.diagonal (fun i => (Real.exp (hH.eigenvalues i) : ℂ))).PosDef :=
    Matrix.PosDef.diagonal fun i => Complex.zero_lt_real.mpr (hpos i)
  have hUD : ((U : Matrix ι ι ℂ) *
      Matrix.diagonal (fun i => (Real.exp (hH.eigenvalues i) : ℂ)) *
      star (U : Matrix ι ι ℂ)).PosDef := posDef_conj_unitary U hD
  have hEq : matExp hH = (U : Matrix ι ι ℂ) *
      Matrix.diagonal (fun i => (Real.exp (hH.eigenvalues i) : ℂ)) *
      star (U : Matrix ι ι ℂ) := rfl
  rw [matLog_congr hEq (matExp_posDef hH) hUD, matLog_conj_unitary U hD hUD,
    matLog_diagonal_real hpos hD]
  have hdiag : Matrix.diagonal (fun i => (Real.log (Real.exp (hH.eigenvalues i)) : ℂ)) =
      Matrix.diagonal (fun i => (hH.eigenvalues i : ℂ)) := by
    congr 1
    ext i
    rw [Real.log_exp]
  rw [hdiag]
  simpa [U, Unitary.conjStarAlgAut_apply, Function.comp_def] using hH.spectral_theorem.symm

omit [Fintype ι] [DecidableEq ι] in
private lemma isHermitian_smul_real (c : ℝ) {H : Matrix ι ι ℂ} (hH : H.IsHermitian) :
    ((c : ℂ) • H).IsHermitian := by
  rw [Matrix.IsHermitian, Matrix.conjTranspose_smul, Complex.star_def, Complex.conj_ofReal, hH.eq]

private lemma matExp_conj_unitary (U : Matrix.unitaryGroup ι ℂ) {A : Matrix ι ι ℂ}
    (hA : A.IsHermitian)
    (hUA : ((U : Matrix ι ι ℂ) * A * star (U : Matrix ι ι ℂ)).IsHermitian) :
    matExp hUA = (U : Matrix ι ι ℂ) * matExp hA * star (U : Matrix ι ι ℂ) := by
  rw [matExp_eq_cfc hUA, matExp_eq_cfc hA]
  let φ : Matrix ι ι ℂ →⋆ₐ[ℝ] Matrix ι ι ℂ :=
    (Unitary.conjStarAlgAut ℂ (Matrix ι ι ℂ) U).toStarAlgHom.restrictScalars ℝ
  have hφ : Continuous φ := by
    change Continuous (fun X : Matrix ι ι ℂ => (U : Matrix ι ι ℂ) * X * star (U : Matrix ι ι ℂ))
    fun_prop
  have hcont : ContinuousOn Real.exp (spectrum ℝ A) := Real.continuous_exp.continuousOn
  have hmap := φ.map_cfc Real.exp A hcont hφ hA.isSelfAdjoint hUA.isSelfAdjoint
  simpa [φ, Unitary.conjStarAlgAut_apply] using hmap.symm

private lemma matExp_diagonal_real (r : ι → ℝ)
    (hr : (Matrix.diagonal (fun i => (r i : ℂ))).IsHermitian := by
      rw [Matrix.isHermitian_diagonal_iff]
      intro i
      simp [IsSelfAdjoint]) :
    matExp hr = Matrix.diagonal (fun i => (Real.exp (r i) : ℂ)) := by
  rw [matExp_eq_cfc]
  exact cfc_diagonal_real Real.exp r

private lemma matExp_smul_real {H : Matrix ι ι ℂ} (hH : H.IsHermitian) (c : ℝ) :
    matExp (isHermitian_smul_real c hH) =
      (hH.eigenvectorUnitary : Matrix ι ι ℂ) *
        Matrix.diagonal (fun i => (Real.exp (c * hH.eigenvalues i) : ℂ)) *
        star (hH.eigenvectorUnitary : Matrix ι ι ℂ) := by
  let U := hH.eigenvectorUnitary
  let D : Matrix ι ι ℂ := Matrix.diagonal (fun i => ((c * hH.eigenvalues i : ℝ) : ℂ))
  have hD : D.IsHermitian := by
    rw [Matrix.isHermitian_diagonal_iff]
    intro i
    simp [IsSelfAdjoint]
  have hspec : H = (U : Matrix ι ι ℂ) *
      Matrix.diagonal (fun i => (hH.eigenvalues i : ℂ)) * star (U : Matrix ι ι ℂ) := by
    simpa [U, Unitary.conjStarAlgAut_apply, Function.comp_def] using hH.spectral_theorem
  have hsmul : (c : ℂ) • H = (U : Matrix ι ι ℂ) * D * star (U : Matrix ι ι ℂ) := by
    nth_rw 1 [hspec]
    rw [← Matrix.smul_mul, ← Matrix.mul_smul]
    congr 2
    ext i j
    by_cases hij : i = j <;> simp [D, hij, Complex.ofReal_mul]
  have hUD : ((U : Matrix ι ι ℂ) * D * star (U : Matrix ι ι ℂ)).IsHermitian :=
    hsmul ▸ isHermitian_smul_real c hH
  rw [matExp_congr hsmul (isHermitian_smul_real c hH) hUD, matExp_conj_unitary U hD hUD,
    matExp_diagonal_real (fun i => c * hH.eigenvalues i) hD]

private lemma matLog_smul_pos {c : ℝ} (hc : 0 < c) {A : Matrix ι ι ℂ} (hA : A.PosDef)
    (hcA : ((c : ℂ) • A).PosDef := hA.smul (Complex.zero_lt_real.mpr hc)) :
    matLog hcA = (Real.log c : ℂ) • (1 : Matrix ι ι ℂ) + matLog hA := by
  let U := hA.isHermitian.eigenvectorUnitary
  let lam := hA.isHermitian.eigenvalues
  have hspec : A = (U : Matrix ι ι ℂ) *
      Matrix.diagonal (fun i => (lam i : ℂ)) * star (U : Matrix ι ι ℂ) := by
    simpa [U, lam, Unitary.conjStarAlgAut_apply, Function.comp_def] using
      hA.isHermitian.spectral_theorem
  have hpos_prod : ∀ i : ι, 0 < c * lam i := fun i => mul_pos hc (hA.eigenvalues_pos i)
  let D : Matrix ι ι ℂ := Matrix.diagonal (fun i => ((c * lam i : ℝ) : ℂ))
  have hD : D.PosDef := Matrix.PosDef.diagonal fun i => Complex.zero_lt_real.mpr (hpos_prod i)
  have hsmul : (c : ℂ) • A = (U : Matrix ι ι ℂ) * D * star (U : Matrix ι ι ℂ) := by
    nth_rw 1 [hspec]
    rw [← Matrix.smul_mul, ← Matrix.mul_smul]
    congr 2
    ext i j
    by_cases hij : i = j <;> simp [D, hij, Complex.ofReal_mul]
  have hUD : ((U : Matrix ι ι ℂ) * D * star (U : Matrix ι ι ℂ)).PosDef := hsmul ▸ hcA
  rw [matLog_congr hsmul hcA hUD, matLog_conj_unitary U hD hUD,
    matLog_diagonal_real hpos_prod hD]
  have hdiag : Matrix.diagonal (fun i => (Real.log (c * lam i) : ℂ)) =
      (Real.log c : ℂ) • (1 : Matrix ι ι ℂ) +
        Matrix.diagonal (fun i => (Real.log (lam i) : ℂ)) := by
    ext i j
    by_cases hij : i = j
    · subst hij
      simp only [Matrix.diagonal_apply_eq, Matrix.add_apply, Matrix.smul_apply,
        Matrix.one_apply_eq, smul_eq_mul, mul_one]
      rw [Real.log_mul hc.ne' (hA.eigenvalues_pos i).ne', Complex.ofReal_add]
    · simp [hij]
  have hU_unit : (U : Matrix ι ι ℂ) * 1 * star (U : Matrix ι ι ℂ) = 1 := by
    rw [Matrix.mul_one, Unitary.mul_star_self_of_mem U.prop]
  have hlogA : matLog hA =
      (U : Matrix ι ι ℂ) * Matrix.diagonal (fun i => (Real.log (lam i) : ℂ)) *
        star (U : Matrix ι ι ℂ) := rfl
  rw [hdiag, Matrix.mul_add, Matrix.add_mul, Matrix.mul_smul, Matrix.smul_mul, hU_unit, ← hlogA]

/-- Gibbs partition function `Z(β) = ∑ i, exp(-β λ_i)`. -/
noncomputable def gibbsPartition [Nonempty ι] {H : Matrix ι ι ℂ} (hH : H.IsHermitian)
    (β : ℝ) : ℝ :=
  ∑ i : ι, Real.exp (-β * hH.eigenvalues i)

theorem gibbsPartition_pos [Nonempty ι] {H : Matrix ι ι ℂ} (hH : H.IsHermitian) (β : ℝ) :
    0 < gibbsPartition hH β :=
  Finset.sum_pos (fun _ _ => Real.exp_pos _) Finset.univ_nonempty

/-- Quantum Gibbs thermal state `ρ_β = exp(-β H) / Z(β)`. -/
noncomputable def gibbsDensity [Nonempty ι] {H : Matrix ι ι ℂ} (hH : H.IsHermitian)
    (β : ℝ) : PosDefDensity ι where
  M := (((gibbsPartition hH β)⁻¹ : ℝ) : ℂ) • matExp (isHermitian_smul_real (-β) hH)
  posDef := by
    have hZ : (0 : ℝ) < (gibbsPartition hH β)⁻¹ := inv_pos.mpr (gibbsPartition_pos hH β)
    exact (matExp_posDef (isHermitian_smul_real (-β) hH)).smul (Complex.zero_lt_real.mpr hZ)
  trace_one := by
    rw [Matrix.trace_smul, matExp_smul_real hH (-β), Matrix.trace_mul_cycle,
      Unitary.coe_star_mul_self, Matrix.one_mul, Matrix.trace_diagonal]
    have hsum : (∑ i : ι, (Real.exp (-β * hH.eigenvalues i) : ℂ)) =
        (gibbsPartition hH β : ℂ) := by
      simp [gibbsPartition, Complex.ofReal_sum]
    have hZne : (gibbsPartition hH β : ℂ) ≠ 0 := by
      exact_mod_cast (gibbsPartition_pos hH β).ne'
    rw [hsum, smul_eq_mul, Complex.ofReal_inv, inv_mul_cancel₀ hZne]

theorem matLog_gibbsDensity [Nonempty ι] {H : Matrix ι ι ℂ} (hH : H.IsHermitian) (β : ℝ) :
    matLog (gibbsDensity hH β).posDef =
      -(β : ℂ) • H - (Real.log (gibbsPartition hH β) : ℂ) • (1 : Matrix ι ι ℂ) := by
  have hZinv : 0 < (gibbsPartition hH β)⁻¹ := inv_pos.mpr (gibbsPartition_pos hH β)
  have hpos_smul : ((((gibbsPartition hH β)⁻¹ : ℝ) : ℂ) •
      matExp (isHermitian_smul_real (-β) hH)).PosDef :=
    (matExp_posDef (isHermitian_smul_real (-β) hH)).smul (Complex.zero_lt_real.mpr hZinv)
  have hM : (gibbsDensity hH β).M = (((gibbsPartition hH β)⁻¹ : ℝ) : ℂ) •
      matExp (isHermitian_smul_real (-β) hH) := rfl
  rw [matLog_congr hM (gibbsDensity hH β).posDef hpos_smul,
    matLog_smul_pos hZinv (matExp_posDef (isHermitian_smul_real (-β) hH)) hpos_smul,
    matLog_matExp (isHermitian_smul_real (-β) hH), Real.log_inv]
  ext i j
  simp [sub_eq_add_neg, add_comm]

/-- Free-energy identity: `β Tr(ρ H) - S(ρ) + log Z(β) = D(ρ ‖ ρ_β)`. -/
theorem free_energy_eq_relEntropy [Nonempty ι] {H : Matrix ι ι ℂ} (hH : H.IsHermitian)
    (β : ℝ) (ρ : PosDefDensity ι) :
    β * (ρ.M * H).trace.re - vnEntropy ρ + Real.log (gibbsPartition hH β) =
      relEntropy ρ (gibbsDensity hH β) := by
  unfold relEntropy vnEntropy
  rw [matLog_gibbsDensity hH β, Matrix.mul_sub, Matrix.trace_sub, Complex.sub_re]
  have hsub : (ρ.M * (-(β : ℂ) • H - (Real.log (gibbsPartition hH β) : ℂ) •
      (1 : Matrix ι ι ℂ))).trace =
      -((β : ℂ) * (ρ.M * H).trace) - (Real.log (gibbsPartition hH β) : ℂ) := by
    rw [Matrix.mul_sub, Matrix.mul_smul, Matrix.mul_smul, Matrix.mul_one, Matrix.trace_sub,
      Matrix.trace_smul, Matrix.trace_smul, ρ.trace_one, smul_eq_mul, smul_eq_mul, mul_one]
    ring
  rw [hsub, Complex.sub_re, Complex.neg_re, Complex.ofReal_re]
  have hmul_re : ((β : ℂ) * (ρ.M * H).trace).re = β * (ρ.M * H).trace.re := by
    simp [Complex.mul_re]
  rw [hmul_re]
  ring

/-- **Quantum Gibbs Maximum Entropy (variational free-energy form)**:
`S(ρ) - β Tr(ρ H)` is uniquely maximized by `gibbsDensity hH β`. -/
theorem quantum_gibbs_maxent [Nonempty ι] {H : Matrix ι ι ℂ} (hH : H.IsHermitian)
    (β : ℝ) (ρ : PosDefDensity ι) :
    vnEntropy ρ - β * (ρ.M * H).trace.re ≤
      vnEntropy (gibbsDensity hH β) - β * ((gibbsDensity hH β).M * H).trace.re := by
  have hrel := free_energy_eq_relEntropy hH β ρ
  have hrel_g := free_energy_eq_relEntropy hH β (gibbsDensity hH β)
  have h0 : relEntropy (gibbsDensity hH β) (gibbsDensity hH β) = 0 :=
    (relEntropy_eq_zero_iff (gibbsDensity hH β) (gibbsDensity hH β)).mpr rfl
  have hnonneg : 0 ≤ relEntropy ρ (gibbsDensity hH β) :=
    klein_inequality ρ (gibbsDensity hH β)
  linarith

theorem quantum_gibbs_maxent_eq_iff [Nonempty ι] {H : Matrix ι ι ℂ} (hH : H.IsHermitian)
    (β : ℝ) (ρ : PosDefDensity ι) :
    vnEntropy ρ - β * (ρ.M * H).trace.re =
        vnEntropy (gibbsDensity hH β) - β * ((gibbsDensity hH β).M * H).trace.re ↔
      ρ.M = (gibbsDensity hH β).M := by
  have hrel := free_energy_eq_relEntropy hH β ρ
  have hrel_g := free_energy_eq_relEntropy hH β (gibbsDensity hH β)
  have h0 : relEntropy (gibbsDensity hH β) (gibbsDensity hH β) = 0 :=
    (relEntropy_eq_zero_iff (gibbsDensity hH β) (gibbsDensity hH β)).mpr rfl
  have hdiff : relEntropy ρ (gibbsDensity hH β) =
      (vnEntropy (gibbsDensity hH β) - β * ((gibbsDensity hH β).M * H).trace.re) -
        (vnEntropy ρ - β * (ρ.M * H).trace.re) := by
    linarith
  rw [← relEntropy_eq_zero_iff ρ (gibbsDensity hH β), hdiff, sub_eq_zero, eq_comm]

/-- **Fixed-energy Quantum Maximum Entropy**: among all positive-definite states with the same
expected energy `Tr(ρ H) = Tr(ρ_β H)`, `gibbsDensity hH β` uniquely maximizes `vnEntropy`. -/
theorem quantum_maxent_fixed_energy [Nonempty ι] {H : Matrix ι ι ℂ} (hH : H.IsHermitian)
    (β : ℝ) (ρ : PosDefDensity ι)
    (hE : (ρ.M * H).trace.re = ((gibbsDensity hH β).M * H).trace.re) :
    vnEntropy ρ ≤ vnEntropy (gibbsDensity hH β) := by
  have h := quantum_gibbs_maxent hH β ρ
  rw [hE] at h
  linarith

theorem quantum_maxent_fixed_energy_eq_iff [Nonempty ι] {H : Matrix ι ι ℂ} (hH : H.IsHermitian)
    (β : ℝ) (ρ : PosDefDensity ι)
    (hE : (ρ.M * H).trace.re = ((gibbsDensity hH β).M * H).trace.re) :
    vnEntropy ρ = vnEntropy (gibbsDensity hH β) ↔ ρ.M = (gibbsDensity hH β).M := by
  rw [← quantum_gibbs_maxent_eq_iff hH β ρ, hE]
  constructor <;> intro h <;> linarith

end QuantumGibbsMaxEnt

section DiagonalPinching

variable {ι : Type*} [Fintype ι] [DecidableEq ι]

/-- Diagonal pinching `diag(ρ)` of a positive-definite density matrix `ρ`. -/
def diagDensity (ρ : PosDefDensity ι) : PosDefDensity ι where
  M := Matrix.diagonal (Matrix.diag ρ.M)
  posDef := by
    rw [Matrix.posDef_diagonal_iff]
    intro i
    let v : ι → ℂ := Pi.single i 1
    have hv : v ≠ 0 := by
      intro h
      have h1 : v i = 0 := congrFun h i
      simp [v] at h1
    have hpos := ρ.posDef.dotProduct_mulVec_pos hv
    have hquad : star v ⬝ᵥ ρ.M *ᵥ v = ρ.M i i := by
      simp [v, dotProduct, Matrix.mulVec, Pi.single_apply]
    simpa [hquad, Matrix.diag] using hpos
  trace_one := by
    simpa [Matrix.trace, Matrix.diag] using ρ.trace_one

theorem relEntropy_diagDensity (ρ : PosDefDensity ι) :
    relEntropy ρ (diagDensity ρ) = vnEntropy (diagDensity ρ) - vnEntropy ρ := by
  have hlog : matLog (diagDensity ρ).posDef =
      Matrix.diagonal (fun i => (Real.log (ρ.M i i).re : ℂ)) := by
    simpa [diagDensity, Matrix.diag] using matLog_diagonal (diagDensity ρ).posDef
  have htr : (ρ.M * matLog (diagDensity ρ).posDef).trace =
      ((diagDensity ρ).M * matLog (diagDensity ρ).posDef).trace := by
    rw [hlog]
    simp only [Matrix.trace, Matrix.diag, Matrix.mul_diagonal, diagDensity, Matrix.diagonal_apply]
    refine Finset.sum_congr rfl fun i _ => ?_
    simp
  unfold relEntropy vnEntropy
  rw [Matrix.mul_sub, Matrix.trace_sub, htr, Complex.sub_re]
  ring

/-- Diagonal pinching (dephasing) never decreases von Neumann entropy. -/
theorem vnEntropy_le_diag_entropy (ρ : PosDefDensity ι) :
    vnEntropy ρ ≤ vnEntropy (diagDensity ρ) := by
  have h := klein_inequality ρ (diagDensity ρ)
  rw [relEntropy_diagDensity] at h
  linarith

theorem vnEntropy_eq_diag_entropy_iff (ρ : PosDefDensity ι) :
    vnEntropy ρ = vnEntropy (diagDensity ρ) ↔ ρ.M = (diagDensity ρ).M := by
  rw [← relEntropy_eq_zero_iff ρ (diagDensity ρ), relEntropy_diagDensity, sub_eq_zero, eq_comm]

end DiagonalPinching

section BosonicThermalMaxEnt

/-- Thermal oscillator (geometric / Bose-Einstein) photon-number distribution with mean `nbar > 0`. -/
noncomputable def thermalOscillatorDist (nbar : ℝ) (_hn : 0 < nbar) (k : ℕ) : ℝ :=
  (1 / (nbar + 1)) * (nbar / (nbar + 1)) ^ k

lemma thermalOscillatorDist_pos {nbar : ℝ} (hn : 0 < nbar) (k : ℕ) :
    0 < thermalOscillatorDist nbar hn k := by
  unfold thermalOscillatorDist
  positivity

theorem thermalOscillatorDist_hasSum_one (nbar : ℝ) (hn : 0 < nbar) :
    HasSum (thermalOscillatorDist nbar hn) 1 := by
  let r : ℝ := nbar / (nbar + 1)
  have hr0 : 0 ≤ r := div_nonneg hn.le (by linarith)
  have hr1 : r < 1 := (div_lt_one (by linarith)).mpr (by linarith)
  have hgeom : HasSum (fun k : ℕ => r ^ k) (1 - r)⁻¹ := hasSum_geometric_of_lt_one hr0 hr1
  have hscaled := hgeom.mul_left (1 / (nbar + 1))
  have hsum_val : (1 / (nbar + 1)) * (1 - r)⁻¹ = 1 := by
    dsimp [r]
    field_simp
    ring
  rwa [hsum_val] at hscaled

private lemma summable_coe_mul_geometric {r : ℝ} (hr0 : 0 ≤ r) (hr1 : r < 1) :
    Summable (fun k : ℕ => (k : ℝ) * r ^ k) := by
  have hnorm : ‖r‖ < 1 := by simpa [Real.norm_of_nonneg hr0] using hr1
  simpa using summable_pow_mul_geometric_of_norm_lt_one 1 hnorm

private lemma hasSum_coe_mul_geometric {r : ℝ} (hr0 : 0 ≤ r) (hr1 : r < 1) :
    HasSum (fun k : ℕ => (k : ℝ) * r ^ k) (r / (1 - r) ^ 2) := by
  have hs : Summable (fun k : ℕ => (k : ℝ) * r ^ k) := summable_coe_mul_geometric hr0 hr1
  have hgeom : HasSum (fun k : ℕ => r ^ k) (1 - r)⁻¹ := hasSum_geometric_of_lt_one hr0 hr1
  have hsplit : (∑' k : ℕ, (k : ℝ) * r ^ k) =
      0 + ∑' k : ℕ, ((k + 1 : ℕ) : ℝ) * r ^ (k + 1) := by
    simpa using hs.tsum_eq_zero_add
  have hshift : (∑' k : ℕ, ((k + 1 : ℕ) : ℝ) * r ^ (k + 1)) =
      r * (∑' k : ℕ, (k : ℝ) * r ^ k) + r * (1 - r)⁻¹ := by
    have hcongr : (fun k : ℕ => ((k + 1 : ℕ) : ℝ) * r ^ (k + 1)) =
        fun k : ℕ => r * ((k : ℝ) * r ^ k) + r * r ^ k := by
      ext k
      push_cast
      rw [pow_succ']
      ring
    rw [hcongr, (hs.mul_left r).tsum_add (hgeom.summable.mul_left r), tsum_mul_left, tsum_mul_left,
      hgeom.tsum_eq]
  have h1r : 1 - r ≠ 0 := by linarith
  have hcalc : (1 - r) * (∑' k : ℕ, (k : ℝ) * r ^ k) = r * (1 - r)⁻¹ := by linarith
  have htsum : (∑' k : ℕ, (k : ℝ) * r ^ k) = r / (1 - r) ^ 2 := by
    rw [eq_div_iff (pow_ne_zero 2 h1r)]
    calc
      (∑' k : ℕ, (k : ℝ) * r ^ k) * (1 - r) ^ 2
          = ((1 - r) * (∑' k : ℕ, (k : ℝ) * r ^ k)) * (1 - r) := by ring
      _ = r * (1 - r)⁻¹ * (1 - r) := by rw [hcalc]
      _ = r := by field_simp [h1r]
  rw [← htsum]
  exact hs.hasSum

theorem thermalOscillatorDist_mean (nbar : ℝ) (hn : 0 < nbar) :
    HasSum (fun k : ℕ => (k : ℝ) * thermalOscillatorDist nbar hn k) nbar := by
  let r : ℝ := nbar / (nbar + 1)
  have hr0 : 0 ≤ r := div_nonneg hn.le (by linarith)
  have hr1 : r < 1 := (div_lt_one (by linarith)).mpr (by linarith)
  have hmean := (hasSum_coe_mul_geometric hr0 hr1).mul_left (1 / (nbar + 1))
  have hval : (1 / (nbar + 1)) * (r / (1 - r) ^ 2) = nbar := by
    dsimp [r]
    field_simp
    ring
  rw [hval] at hmean
  refine hmean.congr_fun fun k => ?_
  unfold thermalOscillatorDist
  dsimp [r]
  ring

private lemma log_thermalOscillatorDist {nbar : ℝ} (hn : 0 < nbar) (k : ℕ) :
    Real.log (thermalOscillatorDist nbar hn k) =
      -Real.log (nbar + 1) + (k : ℝ) * (Real.log nbar - Real.log (nbar + 1)) := by
  have hn1 : 0 < nbar + 1 := by linarith
  have hdiv_pos : 0 < 1 / (nbar + 1) := by positivity
  have hr_pos : 0 < nbar / (nbar + 1) := div_pos hn hn1
  have hpow_pos : 0 < (nbar / (nbar + 1)) ^ k := pow_pos hr_pos k
  dsimp [thermalOscillatorDist]
  rw [Real.log_mul hdiv_pos.ne' hpow_pos.ne', one_div, Real.log_inv, Real.log_pow,
    Real.log_div hn.ne' hn1.ne']

private lemma cross_entropy_gibbs_hasSum {nbar : ℝ} (hn : 0 < nbar) {q : ℕ → ℝ}
    (hq_sum : HasSum q 1) (hq_mean : HasSum (fun k : ℕ => (k : ℝ) * q k) nbar) :
    HasSum (fun k : ℕ => -(q k * Real.log (thermalOscillatorDist nbar hn k)))
      (bosonicEntropy (nbar + 1 / 2)) := by
  have h1 : HasSum (fun k : ℕ => q k * Real.log (nbar + 1)) (1 * Real.log (nbar + 1)) :=
    hq_sum.mul_right _
  have h2 : HasSum (fun k : ℕ => ((k : ℝ) * q k) * (Real.log (nbar + 1) - Real.log nbar))
      (nbar * (Real.log (nbar + 1) - Real.log nbar)) :=
    hq_mean.mul_right _
  have hsum := h1.add h2
  have hval : 1 * Real.log (nbar + 1) + nbar * (Real.log (nbar + 1) - Real.log nbar) =
      bosonicEntropy (nbar + 1 / 2) := by
    rw [bosonicEntropy_eq_occupation]
    ring
  rw [hval] at hsum
  refine hsum.congr_fun fun k => ?_
  rw [log_thermalOscillatorDist hn k]
  ring

theorem thermalOscillatorDist_entropy (nbar : ℝ) (hn : 0 < nbar) :
    HasSum
      (fun k : ℕ => -(thermalOscillatorDist nbar hn k * Real.log (thermalOscillatorDist nbar hn k)))
      (bosonicEntropy (nbar + 1 / 2)) :=
  cross_entropy_gibbs_hasSum hn (thermalOscillatorDist_hasSum_one nbar hn)
    (thermalOscillatorDist_mean nbar hn)

/-- Shannon entropy `H(q) = -∑' k, q(k) log q(k)` of a distribution `q : ℕ → ℝ`. -/
noncomputable def shannonEntropyNat (q : ℕ → ℝ) : ℝ :=
  ∑' k : ℕ, -(q k * Real.log (q k))

private lemma gibbs_term_nonneg {q p : ℝ} (hq : 0 ≤ q) (hp : 0 < p) :
    0 ≤ -(q * Real.log p) + (p - q) - -(q * Real.log q) := by
  rcases eq_or_lt_of_le hq with rfl | hq_pos
  · simp [hp.le]
  · have hratio : 0 < p / q := div_pos hp hq_pos
    have hlog : Real.log (p / q) ≤ p / q - 1 := Real.log_le_sub_one_of_pos hratio
    have hmul : q * Real.log (p / q) ≤ q * (p / q - 1) :=
      mul_le_mul_of_nonneg_left hlog hq_pos.le
    have hmul' : q * (p / q - 1) = p - q := by
      field_simp [hq_pos.ne']
    rw [hmul', Real.log_div hp.ne' hq_pos.ne'] at hmul
    linarith

private lemma gibbs_term_eq_zero_iff {q p : ℝ} (hq : 0 ≤ q) (hp : 0 < p) :
    -(q * Real.log p) + (p - q) - -(q * Real.log q) = 0 ↔ q = p := by
  constructor
  · intro h
    rcases eq_or_lt_of_le hq with rfl | hq_pos
    · simp only [zero_mul, neg_zero, sub_zero, zero_add] at h
      exact absurd h hp.ne'
    · have hratio : 0 < p / q := div_pos hp hq_pos
      have hlog_eq : Real.log (p / q) = p / q - 1 := by
        have hdiff : q * (Real.log (p / q) - (p / q - 1)) = 0 := by
          rw [Real.log_div hp.ne' hq_pos.ne']
          field_simp [hq_pos.ne']
          linarith
        have := (mul_eq_zero.mp hdiff).resolve_left hq_pos.ne'
        linarith
      have hratio_one : p / q = 1 := by
        by_contra hne
        have hlt := Real.log_lt_sub_one_of_pos hratio hne
        linarith
      exact ((div_eq_one_iff_eq hq_pos.ne').mp hratio_one).symm
  · rintro rfl
    ring

private lemma gibbs_divergence_hasSum {nbar : ℝ} (hn : 0 < nbar) {q : ℕ → ℝ}
    (hq_sum : HasSum q 1) (hq_mean : HasSum (fun k : ℕ => (k : ℝ) * q k) nbar)
    (hq_ent : Summable (fun k => -(q k * Real.log (q k)))) :
    HasSum
      (fun k => -(q k * Real.log (thermalOscillatorDist nbar hn k)) +
        (thermalOscillatorDist nbar hn k - q k) - -(q k * Real.log (q k)))
      (bosonicEntropy (nbar + 1 / 2) - shannonEntropyNat q) := by
  have hcross := cross_entropy_gibbs_hasSum hn hq_sum hq_mean
  have hdiff : HasSum (fun k => thermalOscillatorDist nbar hn k - q k) (1 - 1) :=
    (thermalOscillatorDist_hasSum_one nbar hn).sub hq_sum
  have hsum2 := (hcross.add hdiff).sub hq_ent.hasSum
  simpa [shannonEntropyNat, sub_self, add_zero] using hsum2

/-- **Bosonic Gaussian / Thermal Maximum Entropy on `ℕ`**: among all probability distributions
`q : ℕ → ℝ` with mean photon number `nbar > 0` and summable Shannon entropy, the thermal
Bose-Einstein distribution `thermalOscillatorDist nbar hn` uniquely achieves the maximum entropy
`bosonicEntropy (nbar + 1 / 2)`. -/
theorem bosonic_gaussian_maxent_le (nbar : ℝ) (hn : 0 < nbar) (q : ℕ → ℝ)
    (hq_nonneg : ∀ k, 0 ≤ q k)
    (hq_sum : HasSum q 1)
    (hq_mean : HasSum (fun k : ℕ => (k : ℝ) * q k) nbar)
    (hq_ent : Summable (fun k => -(q k * Real.log (q k)))) :
    shannonEntropyNat q ≤ bosonicEntropy (nbar + 1 / 2) := by
  have hd_hasSum := gibbs_divergence_hasSum hn hq_sum hq_mean hq_ent
  have hd_nonneg : ∀ k, 0 ≤ -(q k * Real.log (thermalOscillatorDist nbar hn k)) +
      (thermalOscillatorDist nbar hn k - q k) - -(q k * Real.log (q k)) := fun k =>
    gibbs_term_nonneg (hq_nonneg k) (thermalOscillatorDist_pos hn k)
  have htsum_nonneg : 0 ≤ bosonicEntropy (nbar + 1 / 2) - shannonEntropyNat q := by
    rw [← hd_hasSum.tsum_eq]
    exact tsum_nonneg hd_nonneg
  linarith

theorem bosonic_gaussian_maxent_eq_iff (nbar : ℝ) (hn : 0 < nbar) (q : ℕ → ℝ)
    (hq_nonneg : ∀ k, 0 ≤ q k)
    (hq_sum : HasSum q 1)
    (hq_mean : HasSum (fun k : ℕ => (k : ℝ) * q k) nbar)
    (hq_ent : Summable (fun k => -(q k * Real.log (q k)))) :
    shannonEntropyNat q = bosonicEntropy (nbar + 1 / 2) ↔
      q = thermalOscillatorDist nbar hn := by
  have hd_hasSum := gibbs_divergence_hasSum hn hq_sum hq_mean hq_ent
  have hd_nonneg : ∀ k, 0 ≤ -(q k * Real.log (thermalOscillatorDist nbar hn k)) +
      (thermalOscillatorDist nbar hn k - q k) - -(q k * Real.log (q k)) := fun k =>
    gibbs_term_nonneg (hq_nonneg k) (thermalOscillatorDist_pos hn k)
  constructor
  · intro heq
    have hzero : ∑' k, (-(q k * Real.log (thermalOscillatorDist nbar hn k)) +
        (thermalOscillatorDist nbar hn k - q k) - -(q k * Real.log (q k))) = 0 := by
      rw [hd_hasSum.tsum_eq, heq, sub_self]
    have hk_zero : ∀ k, -(q k * Real.log (thermalOscillatorDist nbar hn k)) +
        (thermalOscillatorDist nbar hn k - q k) - -(q k * Real.log (q k)) = 0 := fun k =>
      le_antisymm
        ((hd_hasSum.summable.le_tsum k fun j _ => hd_nonneg j).trans_eq hzero)
        (hd_nonneg k)
    ext k
    exact (gibbs_term_eq_zero_iff (hq_nonneg k) (thermalOscillatorDist_pos hn k)).mp (hk_zero k)
  · rintro rfl
    exact (thermalOscillatorDist_entropy nbar hn).tsum_eq

theorem bosonic_gaussian_maxent (nbar : ℝ) (hn : 0 < nbar) (q : ℕ → ℝ)
    (hq_nonneg : ∀ k, 0 ≤ q k)
    (hq_sum : HasSum q 1)
    (hq_mean : HasSum (fun k : ℕ => (k : ℝ) * q k) nbar)
    (hq_ent : Summable (fun k => -(q k * Real.log (q k)))) :
    shannonEntropyNat q ≤ bosonicEntropy (nbar + 1 / 2) ∧
      (shannonEntropyNat q = bosonicEntropy (nbar + 1 / 2) ↔
        q = thermalOscillatorDist nbar hn) :=
  ⟨bosonic_gaussian_maxent_le nbar hn q hq_nonneg hq_sum hq_mean hq_ent,
    bosonic_gaussian_maxent_eq_iff nbar hn q hq_nonneg hq_sum hq_mean hq_ent⟩

end BosonicThermalMaxEnt

end DotProduct.QuantumInfo
