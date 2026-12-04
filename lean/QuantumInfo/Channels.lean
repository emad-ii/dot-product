import QuantumInfo.Basic

/-!
# Quantum Measurement (POVMs & Naimark Dilation) and Quantum Channels (Kraus & Stinespring)

This module formalizes:
1. Positive Operator-Valued Measures (`POVM`), Born probabilities on `StateMixture`,
   POVMs induced by isometries and orthogonal projections (`povmOfIsometryProj`),
   and finite Naimark dilation (`naimark_dilation_fin`) via `CFC.sqrt`.
2. Completely positive trace-preserving maps (`KrausChannel`), action on `StateMixture`
   (`krausApply`), trace preservation, expectation duality, complete positivity under
   arbitrary ancilla extensions, unitary and Lüders channels, and the Stinespring-to-Kraus
   theorem (`stinespringToKraus`).
-/

namespace DotProduct.QuantumInfo

open Submodule UniformSpace
open scoped InnerProductSpace TensorProduct Topology

/-! ### 1. POVMs & Naimark Dilation -/

section POVMs

/-- A Positive Operator-Valued Measure (POVM) indexed by `ι` on a Hilbert space `H`. -/
structure POVM (ι : Type*) (H : Type*) [NormedAddCommGroup H] [InnerProductSpace ℂ H]
    [CompleteSpace H] where
  E : ι → (H →L[ℂ] H)
  hpos : ∀ i, (E i).IsPositive
  hsum : ∀ x y, HasSum (fun i => inner ℂ x (E i y)) (inner ℂ x y)

section POVMProperties

variable {ι H : Type*} [NormedAddCommGroup H] [InnerProductSpace ℂ H] [CompleteSpace H]

lemma POVM.inner_eq_re (M : POVM ι H) (i : ι) (x : H) :
    ((inner ℂ x (M.E i x)).re : ℂ) = inner ℂ x (M.E i x) := by
  have h := (ContinuousLinearMap.isPositive_iff_complex _).mp (M.hpos i) x
  have hsymm : inner ℂ x (M.E i x) = inner ℂ (M.E i x) x := ((M.hpos i).isSymmetric x x).symm
  rw [hsymm]
  exact h.1

lemma POVM.re_inner_nonneg (M : POVM ι H) (i : ι) (x : H) :
    0 ≤ (inner ℂ x (M.E i x)).re :=
  (M.hpos i).re_inner_nonneg_right x

lemma POVM.hasSum_re_inner_self (M : POVM ι H) (x : H) :
    HasSum (fun i => (inner ℂ x (M.E i x)).re) (‖x‖ ^ 2) := by
  have h := (M.hsum x x).map Complex.reCLM.toAddMonoidHom Complex.continuous_re
  have hnorm : (inner ℂ x x).re = ‖x‖ ^ 2 := by
    rw [inner_self_eq_norm_sq_to_K, RCLike.ofReal_eq_complex_ofReal, ← Complex.ofReal_pow,
      Complex.ofReal_re]
  rw [← hnorm]
  exact h.congr_fun fun i => rfl

lemma POVM.re_inner_le_norm_sq (M : POVM ι H) (i : ι) (x : H) :
    (inner ℂ x (M.E i x)).re ≤ ‖x‖ ^ 2 :=
  le_hasSum (M.hasSum_re_inner_self x) i (fun j _ => M.re_inner_nonneg j x)

/-- Born-rule probability of outcome `i` for a mixed state `ρ` and POVM `M`. -/
noncomputable def povmProb (ρ : StateMixture H) (M : POVM ι H) (i : ι) : ℝ :=
  (∑' n, (ρ.w n : ℂ) * inner ℂ (ρ.ψ n) (M.E i (ρ.ψ n))).re

private lemma povmProb_term_eq (ρ : StateMixture H) (M : POVM ι H) (i : ι) (n : ℕ) :
    (ρ.w n : ℂ) * inner ℂ (ρ.ψ n) (M.E i (ρ.ψ n)) =
      ((ρ.w n * (inner ℂ (ρ.ψ n) (M.E i (ρ.ψ n))).re : ℝ) : ℂ) := by
  conv_lhs => rw [← M.inner_eq_re i (ρ.ψ n)]
  rw [Complex.ofReal_mul]

private lemma povmProb_real_summable (ρ : StateMixture H) (M : POVM ι H) (i : ι) :
    Summable (fun n => ρ.w n * (inner ℂ (ρ.ψ n) (M.E i (ρ.ψ n))).re) := by
  refine Summable.of_nonneg_of_le
    (fun n => mul_nonneg (ρ.hw n) (M.re_inner_nonneg i (ρ.ψ n)))
    (fun n => ?_) ρ.hsum.summable
  have hle : (inner ℂ (ρ.ψ n) (M.E i (ρ.ψ n))).re ≤ 1 := by
    simpa [ρ.hnorm n] using M.re_inner_le_norm_sq i (ρ.ψ n)
  exact mul_le_of_le_one_right (ρ.hw n) hle

theorem povmProb_eq_tsum (ρ : StateMixture H) (M : POVM ι H) (i : ι) :
    povmProb ρ M i = ∑' n, ρ.w n * (inner ℂ (ρ.ψ n) (M.E i (ρ.ψ n))).re := by
  unfold povmProb
  simp_rw [povmProb_term_eq, ← Complex.ofReal_tsum, Complex.ofReal_re]

theorem povmProb_nonneg (ρ : StateMixture H) (M : POVM ι H) (i : ι) :
    0 ≤ povmProb ρ M i := by
  rw [povmProb_eq_tsum]
  exact tsum_nonneg fun n => mul_nonneg (ρ.hw n) (M.re_inner_nonneg i (ρ.ψ n))

theorem povmProb_le_one (ρ : StateMixture H) (M : POVM ι H) (i : ι) :
    povmProb ρ M i ≤ 1 := by
  rw [povmProb_eq_tsum]
  refine ((povmProb_real_summable ρ M i).tsum_le_tsum (fun n => ?_) ρ.hsum.summable).trans_eq
    ρ.hsum.tsum_eq
  have hle : (inner ℂ (ρ.ψ n) (M.E i (ρ.ψ n))).re ≤ 1 := by
    simpa [ρ.hnorm n] using M.re_inner_le_norm_sq i (ρ.ψ n)
  exact mul_le_of_le_one_right (ρ.hw n) hle

theorem povmProb_hasSum_one (ρ : StateMixture H) (M : POVM ι H) :
    HasSum (fun i => povmProb ρ M i) 1 := by
  let f : ℕ × ι → ℝ := fun p => ρ.w p.1 * (inner ℂ (ρ.ψ p.1) (M.E p.2 (ρ.ψ p.1))).re
  have hf_nonneg : ∀ p, 0 ≤ f p := fun p => mul_nonneg (ρ.hw p.1) (M.re_inner_nonneg p.2 (ρ.ψ p.1))
  have hf_row : ∀ n, HasSum (fun i => f (n, i)) (ρ.w n) := fun n => by
    have h := (M.hasSum_re_inner_self (ρ.ψ n)).mul_left (ρ.w n)
    simpa [f, ρ.hnorm n] using h
  have hf_sum : Summable f := by
    rw [summable_prod_of_nonneg hf_nonneg]
    refine ⟨fun n => (hf_row n).summable, ?_⟩
    exact ρ.hsum.summable.congr fun n => (hf_row n).tsum_eq.symm
  have h_by_n : HasSum (fun n => ρ.w n) (∑' p, f p) :=
    hf_sum.hasSum.prod_fiberwise hf_row
  have hswap : HasSum (fun p : ι × ℕ => f p.swap) (∑' p, f p) :=
    (Equiv.prodComm ι ℕ).hasSum_iff.mpr hf_sum.hasSum
  have h_by_i : HasSum (fun i => povmProb ρ M i) (∑' p, f p) :=
    hswap.prod_fiberwise fun i => by
      rw [povmProb_eq_tsum]
      exact (povmProb_real_summable ρ M i).hasSum
  rwa [← h_by_n.tsum_eq, ρ.hsum.tsum_eq] at h_by_i

/-- Any isometry `V : H →ₗᵢ[ℂ] H'` and pairwise orthogonal family of closed subspaces
`K : ι → ClosedSubmodule ℂ H'` spanning `H'` (`⨆ i, K i = ⊤`) induce a `POVM ι H`
via `E i = V† P_{K i} V`. -/
noncomputable def povmOfIsometryProj {H' : Type*}
    [NormedAddCommGroup H'] [InnerProductSpace ℂ H'] [CompleteSpace H']
    (V : H →ₗᵢ[ℂ] H') (K : ι → ClosedSubmodule ℂ H')
    (hortho : Pairwise fun i j => (K i).toSubmodule ⟂ (K j).toSubmodule)
    (htop : ⨆ i, K i = ⊤) : POVM ι H where
  E i := V.toContinuousLinearMap.adjoint.comp
    ((K i).toSubmodule.starProjection.comp V.toContinuousLinearMap)
  hpos i :=
    (ContinuousLinearMap.IsPositive.of_isStarProjection
      (isStarProjection_starProjection (U := (K i).toSubmodule))).adjoint_conj
        V.toContinuousLinearMap
  hsum x y := by
    classical
    let F : ι → Submodule ℂ H' := fun i => (K i).toSubmodule
    have : ∀ i, CompleteSpace ↥(F i) := fun i => inferInstanceAs (CompleteSpace (K i))
    have hFortho : OrthogonalFamily ℂ (fun i => ↥(F i)) fun i => (F i).subtypeₗᵢ :=
      OrthogonalFamily.of_pairwise hortho
    have hFtotal : ⊤ ≤ (⨆ i, F i).topologicalClosure := by
      intro z _
      have hz : z ∈ ⨆ i, K i := htop.symm ▸ mem_top
      rw [ClosedSubmodule.mem_iSup] at hz
      rw [← SetLike.mem_coe, Submodule.topologicalClosure_coe]
      exact hz
    let hHilb : IsHilbertSum ℂ (fun i => ↥(F i)) fun i => (F i).subtypeₗᵢ :=
      IsHilbertSum.mkInternal F hFortho hFtotal
    let e := hHilb.linearIsometryEquiv
    have hproj : ∀ z : H', HasSum (fun i => (F i).starProjection z) z := by
      intro z
      have hz := hHilb.hasSum_linearIsometryEquiv_symm (e z)
      rw [e.symm_apply_apply] at hz
      refine hz.congr_fun fun i => ?_
      have hmap := hz.mapL (F i).orthogonalProjectionOnto
      have heq' : (fun j => (F i).orthogonalProjectionOnto ((F j).subtypeₗᵢ (e z j))) =
          fun j => if j = i then e z i else 0 := by
        funext j
        by_cases hji : j = i
        · subst hji
          simp [(F j).orthogonalProjectionOnto_mem_subspace_eq_self (e z j)]
        · simp only [hji, ↓reduceIte]
          exact (F i).orthogonalProjectionOnto_apply_of_mem_orthogonal
            (hortho hji (e z j).prop)
      rw [heq'] at hmap
      have hcoeff : e z i = (F i).orthogonalProjectionOnto z :=
        (hasSum_ite_eq i (e z i)).unique hmap
      rw [hcoeff]
      rfl
    have hinner := (hproj (V y)).mapL (innerSL ℂ (V x))
    simp only [innerSL_apply_apply, V.inner_map_map] at hinner
    refine hinner.congr_fun fun i => ?_
    simp [F, ContinuousLinearMap.adjoint_inner_right]

end POVMProperties

section NaimarkDilation

variable {H : Type*} [NormedAddCommGroup H] [InnerProductSpace ℂ H] [CompleteSpace H]

/-- Ancilla isometry `x ↦ (√(M.E i) x)_i` in `PiLp 2 (fun _ : Fin k => H)` for a finite POVM. -/
noncomputable def naimarkIsometry {k : ℕ} (M : POVM (Fin k) H) :
    H →ₗᵢ[ℂ] PiLp 2 (fun _ : Fin k => H) where
  toFun x := WithLp.toLp 2 (fun i => CFC.sqrt (M.E i) x)
  map_add' x y := by
    apply PiLp.ext
    intro i
    change CFC.sqrt (M.E i) (x + y) = CFC.sqrt (M.E i) x + CFC.sqrt (M.E i) y
    exact map_add _ x y
  map_smul' c x := by
    apply PiLp.ext
    intro i
    change CFC.sqrt (M.E i) (c • x) = c • CFC.sqrt (M.E i) x
    exact map_smul _ c x
  norm_map' x := by
    refine (sq_eq_sq₀ (norm_nonneg _) (norm_nonneg _)).mp ?_
    rw [PiLp.norm_sq_eq_of_L2]
    have hterm : ∀ i : Fin k, ‖CFC.sqrt (M.E i) x‖ ^ 2 = (inner ℂ x (M.E i x)).re := by
      intro i
      let S := CFC.sqrt (M.E i)
      have _h0 : (0 : H →L[ℂ] H) ≤ M.E i :=
        ContinuousLinearMap.nonneg_iff_isPositive.mpr (M.hpos i)
      have hS_sa : IsSelfAdjoint S := (CFC.sqrt_nonneg (M.E i)).isSelfAdjoint
      have hS_mul : S * S = M.E i := CFC.sqrt_mul_sqrt_self (M.E i)
      have hinner : inner ℂ (S x) (S x) = inner ℂ x (M.E i x) := by
        calc inner ℂ (S x) (S x)
            = inner ℂ x (S.adjoint (S x)) := (ContinuousLinearMap.adjoint_inner_right S x (S x)).symm
          _ = inner ℂ x (S (S x)) := by rw [← ContinuousLinearMap.star_eq_adjoint, hS_sa.star_eq]
          _ = inner ℂ x ((S * S) x) := rfl
          _ = inner ℂ x (M.E i x) := by rw [hS_mul]
      rw [← hinner, inner_self_eq_norm_sq_to_K, RCLike.ofReal_eq_complex_ofReal,
        ← Complex.ofReal_pow, Complex.ofReal_re]
    have hsum := (M.hasSum_re_inner_self x).tsum_eq
    rw [tsum_fintype] at hsum
    rw [← hsum]
    refine Finset.sum_congr rfl fun i _ => ?_
    change ‖CFC.sqrt (M.E i) x‖ ^ 2 = (inner ℂ x (M.E i x)).re
    exact hterm i

/-- Coordinate closed submodule at index `i : Fin k` in `PiLp 2 (fun _ : Fin k => H)`. -/
def naimarkSubmodule (H : Type*) [NormedAddCommGroup H] [InnerProductSpace ℂ H] (k : ℕ)
    (i : Fin k) : ClosedSubmodule ℂ (PiLp 2 (fun _ : Fin k => H)) where
  toSubmodule :=
    { carrier := { v | ∀ j, j ≠ i → v j = 0 }
      zero_mem' := fun _ _ => rfl
      add_mem' := fun hu hv j hj => by simp [hu j hj, hv j hj]
      smul_mem' := fun c _ hu j hj => by simp [hu j hj] }
  isClosed' := by
    have heq : { v : PiLp 2 (fun _ : Fin k => H) | ∀ j, j ≠ i → v j = 0 } =
        ⋂ j : Fin k, ⋂ (_ : j ≠ i), (fun v : PiLp 2 (fun _ : Fin k => H) => v j) ⁻¹' {0} := by
      ext v; simp
    rw [heq]
    refine isClosed_iInter fun j => isClosed_iInter fun _ => ?_
    exact isClosed_singleton.preimage (PiLp.continuous_apply 2 (fun _ : Fin k => H) j)

lemma naimarkSubmodule_pairwise_ortho (H : Type*) [NormedAddCommGroup H] [InnerProductSpace ℂ H]
    (k : ℕ) : Pairwise fun i j =>
      (naimarkSubmodule H k i).toSubmodule ⟂ (naimarkSubmodule H k j).toSubmodule := by
  intro i j hij
  rw [Submodule.isOrtho_iff_inner_eq]
  intro u hu v hv
  rw [PiLp.inner_apply]
  refine Finset.sum_eq_zero fun m _ => ?_
  by_cases hmi : m = i
  · subst hmi
    have hmv : v m = 0 := hv m hij
    simp [hmv]
  · have hmu : u m = 0 := hu m hmi
    simp [hmu]

lemma naimarkSubmodule_iSup_eq_top (H : Type*) [NormedAddCommGroup H] [InnerProductSpace ℂ H]
    (k : ℕ) : ⨆ i : Fin k, naimarkSubmodule H k i = ⊤ := by
  refine eq_top_iff.mpr fun v _ => ?_
  have hsub : v ∈ ⨆ i : Fin k, (naimarkSubmodule H k i).toSubmodule := by
    let w : Fin k → PiLp 2 (fun _ : Fin k => H) := fun i =>
      WithLp.toLp 2 (fun j => if j = i then v i else 0)
    have hw_mem : ∀ i, w i ∈ (naimarkSubmodule H k i).toSubmodule := fun i j hj => by
      simp [w, hj]
    have hsum : ∑ i : Fin k, w i = v := by
      apply PiLp.ext
      intro j
      simp [w]
    rw [← hsum]
    exact Submodule.sum_mem _ fun i _ => Submodule.mem_iSup_of_mem i (hw_mem i)
  rw [ClosedSubmodule.mem_iSup]
  exact subset_closure hsub

lemma naimarkSubmodule_starProjection_apply (k : ℕ) (i : Fin k)
    (v : PiLp 2 (fun _ : Fin k => H)) :
    (naimarkSubmodule H k i).toSubmodule.starProjection v =
      WithLp.toLp 2 (fun j => if j = i then v i else 0) := by
  let w : PiLp 2 (fun _ : Fin k => H) := WithLp.toLp 2 (fun j => if j = i then v i else 0)
  have hw_mem : w ∈ (naimarkSubmodule H k i).toSubmodule := by
    intro j hj
    simp [w, hj]
  have hw_orth : v - w ∈ (naimarkSubmodule H k i).toSubmoduleᗮ := by
    rw [Submodule.mem_orthogonal]
    intro u hu
    rw [PiLp.inner_apply]
    refine Finset.sum_eq_zero fun m _ => ?_
    by_cases hmi : m = i
    · subst hmi
      change inner ℂ (u m) (v m - w m) = 0
      simp [w]
    · have hmu : u m = 0 := hu m hmi
      simp [hmu]
  exact Submodule.eq_starProjection_of_mem_orthogonal hw_mem hw_orth

/-- Finite Naimark dilation theorem: every finite `POVM (Fin k) H` arises from an isometry
into `PiLp 2 (fun _ : Fin k => H)` followed by pairwise orthogonal coordinate projections. -/
theorem naimark_dilation_fin {k : ℕ} (M : POVM (Fin k) H) :
    ∃ (V : H →ₗᵢ[ℂ] PiLp 2 (fun _ : Fin k => H))
      (K : Fin k → ClosedSubmodule ℂ (PiLp 2 (fun _ : Fin k => H))),
      (Pairwise fun i j => (K i).toSubmodule ⟂ (K j).toSubmodule) ∧
      (⨆ i, K i = ⊤) ∧
      ∀ i, V.toContinuousLinearMap.adjoint.comp
        ((K i).toSubmodule.starProjection.comp V.toContinuousLinearMap) = M.E i := by
  refine ⟨naimarkIsometry M, naimarkSubmodule H k, naimarkSubmodule_pairwise_ortho H k,
    naimarkSubmodule_iSup_eq_top H k, fun i => ?_⟩
  ext x
  refine ext_inner_left ℂ fun y => ?_
  simp only [ContinuousLinearMap.comp_apply, ContinuousLinearMap.adjoint_inner_right,
    LinearIsometry.coe_toContinuousLinearMap]
  rw [naimarkSubmodule_starProjection_apply, PiLp.inner_apply]
  have hsingle : ∀ j : Fin k,
      inner ℂ ((naimarkIsometry M y) j) (if j = i then (naimarkIsometry M x) i else 0) =
        if j = i then inner ℂ (CFC.sqrt (M.E i) y) (CFC.sqrt (M.E i) x) else 0 := by
    intro j
    split_ifs with hji
    · subst hji; rfl
    · simp
  simp_rw [hsingle, Finset.sum_ite_eq', Finset.mem_univ]
  simp only [↓reduceIte]
  let S := CFC.sqrt (M.E i)
  have _h0 : (0 : H →L[ℂ] H) ≤ M.E i :=
    ContinuousLinearMap.nonneg_iff_isPositive.mpr (M.hpos i)
  have hS_sa : IsSelfAdjoint S := (CFC.sqrt_nonneg (M.E i)).isSelfAdjoint
  have hS_mul : S * S = M.E i := CFC.sqrt_mul_sqrt_self (M.E i)
  calc inner ℂ (S y) (S x)
      = inner ℂ y (S.adjoint (S x)) := (ContinuousLinearMap.adjoint_inner_right S y (S x)).symm
    _ = inner ℂ y (S (S x)) := by rw [← ContinuousLinearMap.star_eq_adjoint, hS_sa.star_eq]
    _ = inner ℂ y ((S * S) x) := rfl
    _ = inner ℂ y (M.E i x) := by rw [hS_mul]

end NaimarkDilation

end POVMs

/-! ### 2. Tensor Helpers for Bounded Operators on Completed Hilbert Tensor Products -/

section TensorOperatorHelpers

variable {E₁ E₂ E₃ F : Type*}
  [NormedAddCommGroup E₁] [InnerProductSpace ℂ E₁]
  [NormedAddCommGroup E₂] [InnerProductSpace ℂ E₂]
  [NormedAddCommGroup E₃] [InnerProductSpace ℂ E₃]
  [NormedAddCommGroup F] [InnerProductSpace ℂ F]

/-- Extension of `f : E₁ →L[ℂ] E₂` acting on the left tensor factor to
`Completion (E₁ ⊗[ℂ] F) →L[ℂ] Completion (E₂ ⊗[ℂ] F)` (`f ⊗̂ I_F`). -/
noncomputable def tensorLeftOp (f : E₁ →L[ℂ] E₂) (F : Type*)
    [NormedAddCommGroup F] [InnerProductSpace ℂ F] :
    Completion (E₁ ⊗[ℂ] F) →L[ℂ] Completion (E₂ ⊗[ℂ] F) :=
  (f.rTensor F).completion

@[simp]
theorem tensorLeftOp_tensorPure (f : E₁ →L[ℂ] E₂) (x : E₁) (y : F) :
    tensorLeftOp f F (tensorPure x y) = tensorPure (f x) y := by
  unfold tensorLeftOp tensorPure
  rw [ContinuousLinearMap.completion_apply_coe, ContinuousLinearMap.rTensor_tmul]

@[simp]
theorem tensorLeftOp_id :
    tensorLeftOp (ContinuousLinearMap.id ℂ E₁) F = ContinuousLinearMap.id ℂ (Completion (E₁ ⊗[ℂ] F)) := by
  ext z
  induction z using Completion.induction_on with
  | hp => exact isClosed_eq (tensorLeftOp _ F).continuous continuous_id
  | ih t =>
    induction t using TensorProduct.inductionOn with
    | tmul x y =>
      change tensorLeftOp (ContinuousLinearMap.id ℂ E₁) F (tensorPure x y) = tensorPure x y
      simp
    | add a b ha hb =>
      simp only [Completion.coe_add, map_add, ContinuousLinearMap.id_apply] at ha hb ⊢
      rw [ha, hb]

theorem tensorLeftOp_comp (g : E₂ →L[ℂ] E₃) (f : E₁ →L[ℂ] E₂) :
    tensorLeftOp (g.comp f) F = (tensorLeftOp g F).comp (tensorLeftOp f F) := by
  ext z
  induction z using Completion.induction_on with
  | hp => exact isClosed_eq (tensorLeftOp _ F).continuous ((tensorLeftOp g F).comp (tensorLeftOp f F)).continuous
  | ih t =>
    induction t using TensorProduct.inductionOn with
    | tmul x y =>
      change tensorLeftOp (g.comp f) F (tensorPure x y) = (tensorLeftOp g F) ((tensorLeftOp f F) (tensorPure x y))
      simp
    | add a b ha hb =>
      simp only [Completion.coe_add, map_add, ContinuousLinearMap.comp_apply] at ha hb ⊢
      rw [ha, hb]

theorem norm_tensorLeftOp_apply_le (f : E₁ →L[ℂ] E₂) (z : Completion (E₁ ⊗[ℂ] F)) :
    ‖tensorLeftOp f F z‖ ≤ ‖f‖ * ‖z‖ := by
  induction z using Completion.induction_on with
  | hp => exact isClosed_le (tensorLeftOp f F).continuous.norm (continuous_const.mul continuous_norm)
  | ih t =>
    unfold tensorLeftOp
    rw [ContinuousLinearMap.completion_apply_coe, Completion.norm_coe, Completion.norm_coe]
    exact (f.rTensor F).le_opNorm t |>.trans
      (mul_le_mul_of_nonneg_right (ContinuousLinearMap.norm_rTensor_le F f) (norm_nonneg t))

theorem norm_tensorLeftOp_le (f : E₁ →L[ℂ] E₂) : ‖tensorLeftOp f F‖ ≤ ‖f‖ :=
  ContinuousLinearMap.opNorm_le_bound _ (norm_nonneg f) (norm_tensorLeftOp_apply_le f)

theorem tensorLeftOp_adjoint [CompleteSpace E₁] [CompleteSpace E₂] [CompleteSpace F]
    (f : E₁ →L[ℂ] E₂) :
    (tensorLeftOp f F).adjoint = tensorLeftOp f.adjoint F := by
  refine ContinuousLinearMap.ext fun v => ext_inner_left ℂ fun u => ?_
  rw [ContinuousLinearMap.adjoint_inner_right]
  have h1 : ∀ (x : E₁) (e₁ : F),
      inner ℂ (tensorLeftOp f F (tensorPure x e₁)) v =
        inner ℂ (tensorPure x e₁) (tensorLeftOp f.adjoint F v) := by
    intro x e₁
    refine dense_span_tensorPure.induction ?_
      (isClosed_eq ((innerSL ℂ _).continuous) ((innerSL ℂ _).continuous.comp (tensorLeftOp f.adjoint F).continuous)) v
    intro w hw
    induction hw using Submodule.span_induction with
    | mem z hz =>
      obtain ⟨⟨y, e₂⟩, rfl⟩ := hz
      simp only [tensorLeftOp_tensorPure, inner_tensorPure, ContinuousLinearMap.adjoint_inner_right]
    | zero => simp
    | add a b _ _ ha hb => simp only [map_add, inner_add_right, ha, hb]
    | smul c a _ ha => simp only [map_smul, inner_smul_right, ha]
  refine dense_span_tensorPure.induction ?_
    (isClosed_eq
      (continuous_inner.comp ((tensorLeftOp f F).continuous.prodMk continuous_const))
      (continuous_inner.comp (continuous_id.prodMk continuous_const))) u
  intro w hw
  induction hw using Submodule.span_induction with
  | mem z hz =>
    obtain ⟨⟨x, e₁⟩, rfl⟩ := hz
    exact h1 x e₁
  | zero => simp
  | add a b _ _ ha hb => simp only [map_add, inner_add_left, ha, hb]
  | smul c a _ ha => simp only [map_smul, inner_smul_left, ha]

end TensorOperatorHelpers

/-! ### 3. Kraus Channels (CPTP Maps) & Stinespring Dilation -/

section KrausChannels

/-- A Kraus channel (CPTP map) from `H_A` to `H_B` indexed by `ι`. -/
structure KrausChannel (ι H_A H_B : Type*)
    [NormedAddCommGroup H_A] [InnerProductSpace ℂ H_A] [CompleteSpace H_A]
    [NormedAddCommGroup H_B] [InnerProductSpace ℂ H_B] [CompleteSpace H_B] where
  K : ι → (H_A →L[ℂ] H_B)
  hsum : ∀ x y, HasSum (fun i => inner ℂ (K i x) (K i y)) (inner ℂ x y)

section KrausApply

variable {H_A H_B : Type*}
  [NormedAddCommGroup H_A] [InnerProductSpace ℂ H_A] [CompleteSpace H_A]
  [NormedAddCommGroup H_B] [InnerProductSpace ℂ H_B] [CompleteSpace H_B]

lemma KrausChannel.hasSum_norm_sq {ι : Type*} (Φ : KrausChannel ι H_A H_B) (x : H_A) :
    HasSum (fun i => ‖Φ.K i x‖ ^ 2) (‖x‖ ^ 2) := by
  have h := (Φ.hsum x x).map Complex.reCLM.toAddMonoidHom Complex.continuous_re
  have hnorm : ∀ y : H_B, (inner ℂ y y).re = ‖y‖ ^ 2 := fun y => by
    rw [inner_self_eq_norm_sq_to_K, RCLike.ofReal_eq_complex_ofReal, ← Complex.ofReal_pow,
      Complex.ofReal_re]
  have hnormA : (inner ℂ x x).re = ‖x‖ ^ 2 := by
    rw [inner_self_eq_norm_sq_to_K, RCLike.ofReal_eq_complex_ofReal, ← Complex.ofReal_pow,
      Complex.ofReal_re]
  rw [← hnormA]
  exact h.congr_fun fun i => (hnorm (Φ.K i x)).symm

lemma KrausChannel.norm_apply_le {ι : Type*} (Φ : KrausChannel ι H_A H_B) (i : ι) (x : H_A) :
    ‖Φ.K i x‖ ≤ ‖x‖ := by
  have hsq : ‖Φ.K i x‖ ^ 2 ≤ ‖x‖ ^ 2 :=
    le_hasSum (Φ.hasSum_norm_sq x) i (fun j _ => sq_nonneg _)
  exact (sq_le_sq₀ (norm_nonneg _) (norm_nonneg _)).mp hsq

private lemma hasSum_prod_swap_fiberwise {α β γ : Type*} [AddCommMonoid α] [TopologicalSpace α]
    [ContinuousAdd α] [RegularSpace α] {f : β × γ → α} {g : γ → α} {a : α} (hf : HasSum f a)
    (hrow : ∀ c, HasSum (fun b => f (b, c)) (g c)) : HasSum g a := by
  have hswap : HasSum (fun p : γ × β => f (p.2, p.1)) a :=
    (Equiv.prodComm γ β).hasSum_iff.mpr hf
  exact hswap.prod_fiberwise hrow

private noncomputable def krausDoubleTerm (Φ : KrausChannel ℕ H_A H_B) (ρ : StateMixture H_A)
    (x : H_B) (p : ℕ × ℕ) : H_B :=
  (ρ.w p.1 : ℂ) • (inner ℂ (Φ.K p.2 (ρ.ψ p.1)) x • Φ.K p.2 (ρ.ψ p.1))

private noncomputable def krausDoubleMaj (Φ : KrausChannel ℕ H_A H_B) (ρ : StateMixture H_A)
    (x : H_B) (p : ℕ × ℕ) : ℝ :=
  ρ.w p.1 * ‖Φ.K p.2 (ρ.ψ p.1)‖ ^ 2 * ‖x‖

private lemma krausDoubleMaj_row_hasSum (Φ : KrausChannel ℕ H_A H_B) (ρ : StateMixture H_A)
    (x : H_B) (n : ℕ) :
    HasSum (fun i => krausDoubleMaj Φ ρ x (n, i)) (ρ.w n * ‖x‖) := by
  have h := ((Φ.hasSum_norm_sq (ρ.ψ n)).mul_left (ρ.w n)).mul_right ‖x‖
  rw [ρ.hnorm n, one_pow, mul_one] at h
  exact h.congr_fun fun i => rfl

private lemma krausDoubleMaj_summable (Φ : KrausChannel ℕ H_A H_B) (ρ : StateMixture H_A)
    (x : H_B) : Summable (krausDoubleMaj Φ ρ x) := by
  unfold krausDoubleMaj
  rw [summable_prod_of_nonneg (fun p =>
    mul_nonneg (mul_nonneg (ρ.hw p.1) (sq_nonneg _)) (norm_nonneg x))]
  refine ⟨fun n => (krausDoubleMaj_row_hasSum Φ ρ x n).summable, ?_⟩
  exact (ρ.hsum.summable.mul_right ‖x‖).congr fun n =>
    (krausDoubleMaj_row_hasSum Φ ρ x n).tsum_eq.symm

private lemma krausDoubleTerm_norm_le (Φ : KrausChannel ℕ H_A H_B) (ρ : StateMixture H_A)
    (x : H_B) (p : ℕ × ℕ) :
    ‖krausDoubleTerm Φ ρ x p‖ ≤ krausDoubleMaj Φ ρ x p := by
  unfold krausDoubleTerm krausDoubleMaj
  rw [norm_smul, norm_smul, Complex.norm_real, Real.norm_of_nonneg (ρ.hw p.1)]
  calc ρ.w p.1 * (‖inner ℂ (Φ.K p.2 (ρ.ψ p.1)) x‖ * ‖Φ.K p.2 (ρ.ψ p.1)‖)
      ≤ ρ.w p.1 * ((‖Φ.K p.2 (ρ.ψ p.1)‖ * ‖x‖) * ‖Φ.K p.2 (ρ.ψ p.1)‖) := by
        gcongr
        · exact ρ.hw p.1
        · exact norm_inner_le_norm _ _
    _ = ρ.w p.1 * ‖Φ.K p.2 (ρ.ψ p.1)‖ ^ 2 * ‖x‖ := by ring

private lemma krausApply_double_norm_summable (Φ : KrausChannel ℕ H_A H_B) (ρ : StateMixture H_A)
    (x : H_B) : Summable (fun p => ‖krausDoubleTerm Φ ρ x p‖) :=
  Summable.of_nonneg_of_le (fun _ => norm_nonneg _)
    (krausDoubleTerm_norm_le Φ ρ x) (krausDoubleMaj_summable Φ ρ x)

private lemma krausApply_double_summable (Φ : KrausChannel ℕ H_A H_B) (ρ : StateMixture H_A)
    (x : H_B) : Summable (krausDoubleTerm Φ ρ x) :=
  (krausApply_double_norm_summable Φ ρ x).of_norm

private lemma krausApply_term_hasSum (Φ : KrausChannel ℕ H_A H_B) (ρ : StateMixture H_A)
    (x : H_B) (i : ℕ) :
    HasSum (fun n => krausDoubleTerm Φ ρ x (n, i))
      (Φ.K i (stateOp ρ ((Φ.K i).adjoint x))) := by
  have hs := (stateOp_summable ρ ((Φ.K i).adjoint x)).hasSum.mapL (Φ.K i)
  change HasSum _ (Φ.K i (stateOp ρ ((Φ.K i).adjoint x))) at hs
  refine hs.congr_fun fun n => ?_
  simp [krausDoubleTerm, ContinuousLinearMap.adjoint_inner_right]

private lemma krausApply_hasSum (Φ : KrausChannel ℕ H_A H_B) (ρ : StateMixture H_A) (x : H_B) :
    HasSum (fun i => Φ.K i (stateOp ρ ((Φ.K i).adjoint x)))
      (∑' p : ℕ × ℕ, krausDoubleTerm Φ ρ x p) :=
  hasSum_prod_swap_fiberwise (krausApply_double_summable Φ ρ x).hasSum
    (fun i => krausApply_term_hasSum Φ ρ x i)

theorem krausApply_summable (Φ : KrausChannel ℕ H_A H_B) (ρ : StateMixture H_A) (x : H_B) :
    Summable (fun i => Φ.K i (stateOp ρ ((Φ.K i).adjoint x))) :=
  (krausApply_hasSum Φ ρ x).summable

private lemma krausApply_tsum_norm_le (Φ : KrausChannel ℕ H_A H_B) (ρ : StateMixture H_A)
    (x : H_B) :
    ‖∑' i, Φ.K i (stateOp ρ ((Φ.K i).adjoint x))‖ ≤ ‖x‖ := by
  have hgn : Summable (fun p => ‖krausDoubleTerm Φ ρ x p‖) :=
    krausApply_double_norm_summable Φ ρ x
  rw [(krausApply_hasSum Φ ρ x).tsum_eq]
  have hM_sum : Summable (krausDoubleMaj Φ ρ x) := krausDoubleMaj_summable Φ ρ x
  have hM_by_n : HasSum (fun n => ρ.w n * ‖x‖) (∑' p : ℕ × ℕ, krausDoubleMaj Φ ρ x p) :=
    hM_sum.hasSum.prod_fiberwise (fun n => krausDoubleMaj_row_hasSum Φ ρ x n)
  have hM_eq : ∑' p : ℕ × ℕ, krausDoubleMaj Φ ρ x p = ‖x‖ := by
    rw [← hM_by_n.tsum_eq, tsum_mul_right, ρ.hsum.tsum_eq, one_mul]
  calc ‖∑' p : ℕ × ℕ, krausDoubleTerm Φ ρ x p‖
      ≤ ∑' p : ℕ × ℕ, ‖krausDoubleTerm Φ ρ x p‖ := norm_tsum_le_tsum_norm hgn
    _ ≤ ∑' p : ℕ × ℕ, krausDoubleMaj Φ ρ x p :=
        Summable.tsum_le_tsum (krausDoubleTerm_norm_le Φ ρ x) hgn hM_sum
    _ = ‖x‖ := hM_eq

/-- Action of a countable Kraus channel `Φ` on a mixed state `ρ`, producing a bounded
density operator on `H_B`. -/
noncomputable def krausApply (Φ : KrausChannel ℕ H_A H_B) (ρ : StateMixture H_A) :
    H_B →L[ℂ] H_B :=
  LinearMap.mkContinuous
    { toFun := fun x => ∑' i, Φ.K i (stateOp ρ ((Φ.K i).adjoint x))
      map_add' := fun x y => by
        simp only [map_add]
        exact (krausApply_summable Φ ρ x).tsum_add (krausApply_summable Φ ρ y)
      map_smul' := fun c x => by
        simp only [RingHom.id_apply, map_smul]
        have hs := ((krausApply_summable Φ ρ x).hasSum.mapL (c • ContinuousLinearMap.id ℂ H_B)).tsum_eq
        refine Eq.trans ?_ hs
        congr 1 }
    1 (fun x => by simpa using krausApply_tsum_norm_le Φ ρ x)

theorem krausApply_apply (Φ : KrausChannel ℕ H_A H_B) (ρ : StateMixture H_A) (x : H_B) :
    krausApply Φ ρ x = ∑' i, Φ.K i (stateOp ρ ((Φ.K i).adjoint x)) := rfl

theorem krausApply_norm_le (Φ : KrausChannel ℕ H_A H_B) (ρ : StateMixture H_A) :
    ‖krausApply Φ ρ‖ ≤ 1 :=
  LinearMap.mkContinuous_norm_le _ zero_le_one _

theorem krausApply_isPositive (Φ : KrausChannel ℕ H_A H_B) (ρ : StateMixture H_A) :
    (krausApply Φ ρ).IsPositive := by
  rw [ContinuousLinearMap.isPositive_iff_complex]
  intro x
  have hs := ((krausApply_summable Φ ρ x).hasSum.mapL (innerSL ℂ x)).tsum_eq
  change ∑' i, inner ℂ x (Φ.K i (stateOp ρ ((Φ.K i).adjoint x))) =
    inner ℂ x (krausApply Φ ρ x) at hs
  have hterm : ∀ i,
      ((inner ℂ x (Φ.K i (stateOp ρ ((Φ.K i).adjoint x)))).re : ℂ) =
        inner ℂ x (Φ.K i (stateOp ρ ((Φ.K i).adjoint x))) ∧
      0 ≤ (inner ℂ x (Φ.K i (stateOp ρ ((Φ.K i).adjoint x)))).re := fun i => by
    have hpos : (Φ.K i ∘L stateOp ρ ∘L (Φ.K i).adjoint).IsPositive :=
      (stateOp_isPositive ρ).conj_adjoint (Φ.K i)
    have h := (ContinuousLinearMap.isPositive_iff_complex _).mp hpos x
    have hsymm : inner ℂ x ((Φ.K i ∘L stateOp ρ ∘L (Φ.K i).adjoint) x) =
        inner ℂ ((Φ.K i ∘L stateOp ρ ∘L (Φ.K i).adjoint) x) x :=
      (hpos.isSymmetric x x).symm
    rw [← hsymm] at h
    exact h
  have hre_eq : inner ℂ x (krausApply Φ ρ x) =
      ((∑' i, (inner ℂ x (Φ.K i (stateOp ρ ((Φ.K i).adjoint x)))).re : ℝ) : ℂ) := by
    rw [← hs, Complex.ofReal_tsum]
    congr 1; ext i; exact (hterm i).1.symm
  have hsymm_full : inner ℂ (krausApply Φ ρ x) x = inner ℂ x (krausApply Φ ρ x) := by
    calc inner ℂ (krausApply Φ ρ x) x
        = starRingEnd ℂ (inner ℂ x (krausApply Φ ρ x)) := (inner_conj_symm _ _).symm
      _ = starRingEnd ℂ ((∑' i, (inner ℂ x (Φ.K i (stateOp ρ ((Φ.K i).adjoint x)))).re : ℝ) : ℂ) := by
          rw [hre_eq]
      _ = ((∑' i, (inner ℂ x (Φ.K i (stateOp ρ ((Φ.K i).adjoint x)))).re : ℝ) : ℂ) :=
          Complex.conj_ofReal _
      _ = inner ℂ x (krausApply Φ ρ x) := hre_eq.symm
  rw [hsymm_full, hre_eq]
  exact ⟨by simp, by simpa using tsum_nonneg fun i => (hterm i).2⟩

theorem krausApply_selfAdjoint (Φ : KrausChannel ℕ H_A H_B) (ρ : StateMixture H_A) :
    IsSelfAdjoint (krausApply Φ ρ) :=
  (krausApply_isPositive Φ ρ).isSelfAdjoint

theorem krausApply_inner_symm (Φ : KrausChannel ℕ H_A H_B) (ρ : StateMixture H_A) (x y : H_B) :
    inner ℂ x (krausApply Φ ρ y) = inner ℂ (krausApply Φ ρ x) y :=
  ((krausApply_isPositive Φ ρ).isSymmetric x y).symm

private noncomputable def krausExpTerm {κ : Type*} (b_B : HilbertBasis κ ℂ H_B)
    (Φ : KrausChannel ℕ H_A H_B) (ρ : StateMixture H_A) (B : H_B →L[ℂ] H_B)
    (p : (ℕ × ℕ) × κ) : ℂ :=
  (ρ.w p.1.1 : ℂ) *
    (inner ℂ (B.adjoint (Φ.K p.1.2 (ρ.ψ p.1.1))) (b_B p.2) *
      inner ℂ (b_B p.2) (Φ.K p.1.2 (ρ.ψ p.1.1)))

private noncomputable def krausExpMaj (Φ : KrausChannel ℕ H_A H_B) (ρ : StateMixture H_A)
    (B : H_B →L[ℂ] H_B) (q : ℕ × ℕ) : ℝ :=
  ρ.w q.1 * ((‖B‖ ^ 2 + 1) / 2) * ‖Φ.K q.2 (ρ.ψ q.1)‖ ^ 2

private lemma krausExpMaj_row_hasSum (Φ : KrausChannel ℕ H_A H_B) (ρ : StateMixture H_A)
    (B : H_B →L[ℂ] H_B) (n : ℕ) :
    HasSum (fun i => krausExpMaj Φ ρ B (n, i)) (ρ.w n * ((‖B‖ ^ 2 + 1) / 2)) := by
  have h := (Φ.hasSum_norm_sq (ρ.ψ n)).mul_left (ρ.w n * ((‖B‖ ^ 2 + 1) / 2))
  simpa [krausExpMaj, ρ.hnorm n] using h

private lemma krausApply_expectation_triple_summable {κ : Type*} (b_B : HilbertBasis κ ℂ H_B)
    (Φ : KrausChannel ℕ H_A H_B) (ρ : StateMixture H_A) (B : H_B →L[ℂ] H_B) :
    Summable (krausExpTerm b_B Φ ρ B) := by
  refine Summable.of_norm ?_
  rw [summable_prod_of_nonneg (fun _ => norm_nonneg _)]
  have hbound : ∀ (q : ℕ × ℕ) (j : κ),
      ‖krausExpTerm b_B Φ ρ B (q, j)‖ ≤
        ρ.w q.1 * ((‖inner ℂ (b_B j) (B.adjoint (Φ.K q.2 (ρ.ψ q.1)))‖ ^ 2 +
          ‖inner ℂ (b_B j) (Φ.K q.2 (ρ.ψ q.1))‖ ^ 2) / 2) := by
    intro q j
    dsimp only [krausExpTerm]
    rw [norm_mul, norm_mul, Complex.norm_real, Real.norm_of_nonneg (ρ.hw q.1),
      norm_inner_symm (B.adjoint (Φ.K q.2 (ρ.ψ q.1))) (b_B j)]
    refine mul_le_mul_of_nonneg_left ?_ (ρ.hw q.1)
    nlinarith [sq_nonneg (‖inner ℂ (b_B j) (B.adjoint (Φ.K q.2 (ρ.ψ q.1)))‖ -
      ‖inner ℂ (b_B j) (Φ.K q.2 (ρ.ψ q.1))‖)]
  have hinner : ∀ q : ℕ × ℕ, Summable (fun j : κ => ‖krausExpTerm b_B Φ ρ B (q, j)‖) := fun q => by
    have hmaj : Summable (fun j : κ =>
        ρ.w q.1 * ((‖inner ℂ (b_B j) (B.adjoint (Φ.K q.2 (ρ.ψ q.1)))‖ ^ 2 +
          ‖inner ℂ (b_B j) (Φ.K q.2 (ρ.ψ q.1))‖ ^ 2) / 2)) :=
      (((hilbertBasis_norm_sq_hasSum b_B (B.adjoint (Φ.K q.2 (ρ.ψ q.1)))).summable.add
        (hilbertBasis_norm_sq_hasSum b_B (Φ.K q.2 (ρ.ψ q.1))).summable).div_const 2).mul_left
          (ρ.w q.1)
    exact Summable.of_nonneg_of_le (fun _ => norm_nonneg _) (hbound q) hmaj
  refine ⟨hinner, ?_⟩
  have hM_sum : Summable (krausExpMaj Φ ρ B) := by
    unfold krausExpMaj
    rw [summable_prod_of_nonneg (fun q =>
      mul_nonneg (mul_nonneg (ρ.hw q.1) (div_nonneg (add_nonneg (sq_nonneg _) zero_le_one) zero_le_two))
        (sq_nonneg _))]
    refine ⟨fun n => (krausExpMaj_row_hasSum Φ ρ B n).summable, ?_⟩
    exact (ρ.hsum.summable.mul_right ((‖B‖ ^ 2 + 1) / 2)).congr fun n =>
      (krausExpMaj_row_hasSum Φ ρ B n).tsum_eq.symm
  refine Summable.of_nonneg_of_le (fun _ => tsum_nonneg fun _ => norm_nonneg _) (fun q => ?_) hM_sum
  have hmaj_has : HasSum (fun j : κ =>
      ρ.w q.1 * ((‖inner ℂ (b_B j) (B.adjoint (Φ.K q.2 (ρ.ψ q.1)))‖ ^ 2 +
        ‖inner ℂ (b_B j) (Φ.K q.2 (ρ.ψ q.1))‖ ^ 2) / 2))
      (ρ.w q.1 * ((‖B.adjoint (Φ.K q.2 (ρ.ψ q.1))‖ ^ 2 +
        ‖Φ.K q.2 (ρ.ψ q.1)‖ ^ 2) / 2)) :=
    (((hilbertBasis_norm_sq_hasSum b_B (B.adjoint (Φ.K q.2 (ρ.ψ q.1)))).add
      (hilbertBasis_norm_sq_hasSum b_B (Φ.K q.2 (ρ.ψ q.1)))).div_const 2).mul_left (ρ.w q.1)
  have hle1 := ((hinner q).tsum_le_tsum (hbound q) hmaj_has.summable).trans_eq hmaj_has.tsum_eq
  have hadj : ‖B.adjoint (Φ.K q.2 (ρ.ψ q.1))‖ ≤ ‖B‖ * ‖Φ.K q.2 (ρ.ψ q.1)‖ := by
    calc ‖B.adjoint (Φ.K q.2 (ρ.ψ q.1))‖
        ≤ ‖B.adjoint‖ * ‖Φ.K q.2 (ρ.ψ q.1)‖ := B.adjoint.le_opNorm _
      _ = ‖B‖ * ‖Φ.K q.2 (ρ.ψ q.1)‖ := by rw [LinearIsometryEquiv.norm_map]
  have hadj_sq : ‖B.adjoint (Φ.K q.2 (ρ.ψ q.1))‖ ^ 2 ≤ ‖B‖ ^ 2 * ‖Φ.K q.2 (ρ.ψ q.1)‖ ^ 2 := by
    calc ‖B.adjoint (Φ.K q.2 (ρ.ψ q.1))‖ ^ 2
        ≤ (‖B‖ * ‖Φ.K q.2 (ρ.ψ q.1)‖) ^ 2 := pow_le_pow_left₀ (norm_nonneg _) hadj 2
      _ = ‖B‖ ^ 2 * ‖Φ.K q.2 (ρ.ψ q.1)‖ ^ 2 := mul_pow _ _ 2
  calc (∑' j : κ, ‖krausExpTerm b_B Φ ρ B (q, j)‖)
      ≤ ρ.w q.1 * ((‖B.adjoint (Φ.K q.2 (ρ.ψ q.1))‖ ^ 2 +
          ‖Φ.K q.2 (ρ.ψ q.1)‖ ^ 2) / 2) := hle1
    _ ≤ krausExpMaj Φ ρ B q := by
        simp only [krausExpMaj]
        rw [mul_assoc (ρ.w q.1)]
        refine mul_le_mul_of_nonneg_left ?_ (ρ.hw q.1)
        nlinarith

theorem krausApply_expectation_hasSum {κ : Type*} (b_B : HilbertBasis κ ℂ H_B)
    (Φ : KrausChannel ℕ H_A H_B) (ρ : StateMixture H_A) (B : H_B →L[ℂ] H_B) :
    HasSum (fun j : κ => inner ℂ (b_B j) (krausApply Φ ρ (B (b_B j))))
      (∑' i : ℕ, ∑' n : ℕ, (ρ.w n : ℂ) *
        inner ℂ (ρ.ψ n) (((Φ.K i).adjoint.comp (B.comp (Φ.K i))) (ρ.ψ n))) := by
  have hf : Summable (krausExpTerm b_B Φ ρ B) := krausApply_expectation_triple_summable b_B Φ ρ B
  have h_by_q : HasSum (fun q : ℕ × ℕ =>
      (ρ.w q.1 : ℂ) * inner ℂ (ρ.ψ q.1) (((Φ.K q.2).adjoint.comp (B.comp (Φ.K q.2))) (ρ.ψ q.1)))
      (∑' p, krausExpTerm b_B Φ ρ B p) :=
    hf.hasSum.prod_fiberwise
      (g := fun q : ℕ × ℕ =>
        (ρ.w q.1 : ℂ) * inner ℂ (ρ.ψ q.1) (((Φ.K q.2).adjoint.comp (B.comp (Φ.K q.2))) (ρ.ψ q.1)))
      fun q => by
        have h := (b_B.hasSum_inner_mul_inner (B.adjoint (Φ.K q.2 (ρ.ψ q.1)))
          (Φ.K q.2 (ρ.ψ q.1))).mul_left (ρ.w q.1 : ℂ)
        rw [ContinuousLinearMap.adjoint_inner_left] at h
        simpa [krausExpTerm, ContinuousLinearMap.adjoint_inner_right] using h
  have h_by_i : HasSum (fun i : ℕ => ∑' n : ℕ, (ρ.w n : ℂ) *
      inner ℂ (ρ.ψ n) (((Φ.K i).adjoint.comp (B.comp (Φ.K i))) (ρ.ψ n)))
      (∑' p, krausExpTerm b_B Φ ρ B p) := by
    refine hasSum_prod_swap_fiberwise h_by_q fun i => ?_
    have hinj : Function.Injective (fun n : ℕ => (n, i)) :=
      fun _ _ h => (Prod.ext_iff.mp h).1
    exact (h_by_q.summable.comp_injective hinj).hasSum
  have h_by_j : HasSum (fun j : κ => inner ℂ (b_B j) (krausApply Φ ρ (B (b_B j))))
      (∑' p, krausExpTerm b_B Φ ρ B p) := by
    refine hasSum_prod_swap_fiberwise hf.hasSum fun j => ?_
    have hinj_j : Function.Injective (fun q : ℕ × ℕ => (q, j)) :=
      fun _ _ h => (Prod.ext_iff.mp h).1
    have hj_prod : Summable (fun q : ℕ × ℕ => krausExpTerm b_B Φ ρ B (q, j)) :=
      hf.comp_injective hinj_j
    have hj_eq : ∑' q : ℕ × ℕ, krausExpTerm b_B Φ ρ B (q, j) =
        inner ℂ (b_B j) (krausApply Φ ρ (B (b_B j))) := by
      have hi : HasSum (fun i : ℕ =>
          inner ℂ (b_B j) (Φ.K i (stateOp ρ ((Φ.K i).adjoint (B (b_B j))))))
          (∑' q : ℕ × ℕ, krausExpTerm b_B Φ ρ B (q, j)) := by
        refine hasSum_prod_swap_fiberwise hj_prod.hasSum fun i => ?_
        have h1 := inner_stateOp_hasSum ρ ((Φ.K i).adjoint (b_B j)) ((Φ.K i).adjoint (B (b_B j)))
        rw [ContinuousLinearMap.adjoint_inner_left] at h1
        refine h1.congr_fun fun n => ?_
        dsimp only [krausExpTerm]
        rw [ContinuousLinearMap.adjoint_inner_right, ContinuousLinearMap.adjoint_inner_left]
        conv_rhs => rw [ContinuousLinearMap.adjoint_inner_left]
      have hkraus := (krausApply_summable Φ ρ (B (b_B j))).hasSum.mapL (innerSL ℂ (b_B j))
      exact hi.unique hkraus
    rw [← hj_eq]
    exact hj_prod.hasSum
  rwa [← h_by_i.tsum_eq] at h_by_j

theorem krausApply_expectation {κ α : Type*} (b_B : HilbertBasis κ ℂ H_B)
    (b_A : HilbertBasis α ℂ H_A) (Φ : KrausChannel ℕ H_A H_B) (ρ : StateMixture H_A)
    (B : H_B →L[ℂ] H_B) :
    ∑' j : κ, inner ℂ (b_B j) (krausApply Φ ρ (B (b_B j))) =
      ∑' i : ℕ, ∑' a : α, inner ℂ (b_A a)
        (stateOp ρ (((Φ.K i).adjoint.comp (B.comp (Φ.K i))) (b_A a))) := by
  rw [(krausApply_expectation_hasSum b_B Φ ρ B).tsum_eq]
  congr 1; ext i
  exact (stateOp_bounded_trace_eq b_A ρ ((Φ.K i).adjoint.comp (B.comp (Φ.K i)))).symm

theorem krausApply_trace_eq_one {κ : Type*} (b_B : HilbertBasis κ ℂ H_B)
    (Φ : KrausChannel ℕ H_A H_B) (ρ : StateMixture H_A) :
    ∑' j : κ, inner ℂ (b_B j) (krausApply Φ ρ (b_B j)) = 1 := by
  have h := (krausApply_expectation_hasSum b_B Φ ρ (ContinuousLinearMap.id ℂ H_B)).tsum_eq
  simp only [ContinuousLinearMap.id_apply, ContinuousLinearMap.id_comp] at h
  rw [h]
  let g : ℕ × ℕ → ℂ := fun p => (ρ.w p.1 : ℂ) * inner ℂ (Φ.K p.2 (ρ.ψ p.1)) (Φ.K p.2 (ρ.ψ p.1))
  have hg_norm : Summable (fun p : ℕ × ℕ => ‖g p‖) := by
    rw [summable_prod_of_nonneg (fun _ => norm_nonneg _)]
    have hrow : ∀ n, HasSum (fun i => ‖g (n, i)‖) (ρ.w n) := fun n => by
      have hs := (Φ.hasSum_norm_sq (ρ.ψ n)).mul_left (ρ.w n)
      rw [ρ.hnorm n, one_pow, mul_one] at hs
      refine hs.congr_fun fun i => ?_
      dsimp only [g]
      rw [norm_mul, Complex.norm_real, Real.norm_of_nonneg (ρ.hw n),
        inner_self_eq_norm_sq_to_K, RCLike.ofReal_eq_complex_ofReal, ← Complex.ofReal_pow,
        Complex.norm_real, Real.norm_of_nonneg (sq_nonneg _)]
    exact ⟨fun n => (hrow n).summable, ρ.hsum.summable.congr fun n => (hrow n).tsum_eq.symm⟩
  have hg : Summable g := hg_norm.of_norm
  have hby_i : HasSum (fun i => ∑' n, (ρ.w n : ℂ) *
      inner ℂ (ρ.ψ n) (((Φ.K i).adjoint.comp (Φ.K i)) (ρ.ψ n))) (∑' p : ℕ × ℕ, g p) :=
    hasSum_prod_swap_fiberwise hg.hasSum fun i => by
      have hinj : Function.Injective (fun n : ℕ => (n, i)) :=
        fun _ _ h => (Prod.ext_iff.mp h).1
      have heq : (fun n : ℕ => (ρ.w n : ℂ) *
          inner ℂ (ρ.ψ n) (((Φ.K i).adjoint.comp (Φ.K i)) (ρ.ψ n))) = fun n => g (n, i) := by
        ext n; simp [g, ContinuousLinearMap.adjoint_inner_right]
      rw [heq]
      exact (hg.comp_injective hinj).hasSum
  have hby_n : HasSum (fun n => (ρ.w n : ℂ)) (∑' p : ℕ × ℕ, g p) :=
    hg.hasSum.prod_fiberwise fun n => by
      have hs := (Φ.hsum (ρ.ψ n) (ρ.ψ n)).mul_left (ρ.w n : ℂ)
      have h1 : inner ℂ (ρ.ψ n) (ρ.ψ n) = 1 := by
        rw [inner_self_eq_norm_sq_to_K, ρ.hnorm n]; simp
      rw [h1, mul_one] at hs
      exact hs
  rw [hby_i.tsum_eq, ← hby_n.tsum_eq, ← Complex.ofReal_tsum,
    ρ.hsum.tsum_eq, Complex.ofReal_one]

end KrausApply

section CompletePositivity

variable {H_A H_B H_E : Type*}
  [NormedAddCommGroup H_A] [InnerProductSpace ℂ H_A] [CompleteSpace H_A]
  [NormedAddCommGroup H_B] [InnerProductSpace ℂ H_B] [CompleteSpace H_B]
  [NormedAddCommGroup H_E] [InnerProductSpace ℂ H_E] [CompleteSpace H_E]

omit [CompleteSpace H_E] in
private lemma rTensor_hasSum_inner (Φ : KrausChannel ℕ H_A H_B) (x y : H_A ⊗[ℂ] H_E) :
    HasSum (fun i => inner ℂ ((Φ.K i).rTensor H_E x) ((Φ.K i).rTensor H_E y)) (inner ℂ x y) := by
  induction x using TensorProduct.inductionOn with
  | tmul a e =>
    induction y using TensorProduct.inductionOn with
    | tmul a' e' =>
      have h := (Φ.hsum a a').mul_right (inner ℂ e e')
      refine h.congr_fun fun i => ?_
      simp [TensorProduct.inner_tmul]
    | add y₁ y₂ hy₁ hy₂ =>
      simp only [map_add, inner_add_right]
      exact hy₁.add hy₂
  | add x₁ x₂ hx₁ hx₂ =>
    simp only [map_add, inner_add_left]
    exact hx₁.add hx₂

omit [CompleteSpace H_E] in
private lemma tensorLeftOp_finset_norm_sq_le (Φ : KrausChannel ℕ H_A H_B)
    (s : Finset ℕ) (z : Completion (H_A ⊗[ℂ] H_E)) :
    ∑ i ∈ s, ‖tensorLeftOp (Φ.K i) H_E z‖ ^ 2 ≤ ‖z‖ ^ 2 := by
  induction z using Completion.induction_on with
  | hp =>
    refine isClosed_le ?_ (continuous_norm.pow 2)
    exact continuous_finsetSum s fun i _ => ((tensorLeftOp (Φ.K i) H_E).continuous.norm).pow 2
  | ih t =>
    have hsum : HasSum (fun i => ‖(Φ.K i).rTensor H_E t‖ ^ 2) (‖t‖ ^ 2) := by
      have h := (rTensor_hasSum_inner Φ t t).map Complex.reCLM.toAddMonoidHom Complex.continuous_re
      change HasSum (fun i => (inner ℂ ((Φ.K i).rTensor H_E t) ((Φ.K i).rTensor H_E t)).re)
        (inner ℂ t t).re at h
      have hnorm_t : (inner ℂ t t).re = ‖t‖ ^ 2 := by
        rw [inner_self_eq_norm_sq_to_K (𝕜 := ℂ) t, RCLike.ofReal_eq_complex_ofReal,
          ← Complex.ofReal_pow, Complex.ofReal_re]
      have hnorm_K : ∀ i, (inner ℂ ((Φ.K i).rTensor H_E t) ((Φ.K i).rTensor H_E t)).re =
          ‖(Φ.K i).rTensor H_E t‖ ^ 2 := fun i => by
        rw [inner_self_eq_norm_sq_to_K (𝕜 := ℂ) ((Φ.K i).rTensor H_E t),
          RCLike.ofReal_eq_complex_ofReal, ← Complex.ofReal_pow, Complex.ofReal_re]
      rw [← hnorm_t]
      exact h.congr_fun fun i => (hnorm_K i).symm
    have hle := sum_le_hasSum s (fun j _ => sq_nonneg _) hsum
    simpa [tensorLeftOp, ContinuousLinearMap.completion_apply_coe, Completion.norm_coe] using hle

/-- Extending a Kraus channel `Φ` by the identity on an arbitrary ancilla Hilbert space `H_E`
produces a valid Kraus channel `Φ ⊗̂ id_E` on the completed tensor products. -/
noncomputable def KrausChannel.tensorId (Φ : KrausChannel ℕ H_A H_B) (H_E : Type*)
    [NormedAddCommGroup H_E] [InnerProductSpace ℂ H_E] [CompleteSpace H_E] :
    KrausChannel ℕ (Completion (H_A ⊗[ℂ] H_E)) (Completion (H_B ⊗[ℂ] H_E)) where
  K i := tensorLeftOp (Φ.K i) H_E
  hsum z w := by
    have hnorm_sq_summable : ∀ u : Completion (H_A ⊗[ℂ] H_E),
        Summable (fun i => ‖tensorLeftOp (Φ.K i) H_E u‖ ^ 2) := fun u =>
      summable_of_sum_le (fun _ => sq_nonneg _) fun s => tensorLeftOp_finset_norm_sq_le Φ s u
    have hnorm_sq_le : ∀ u : Completion (H_A ⊗[ℂ] H_E),
        ∑' i, ‖tensorLeftOp (Φ.K i) H_E u‖ ^ 2 ≤ ‖u‖ ^ 2 := fun u =>
      (hnorm_sq_summable u).tsum_le_of_sum_le fun s => tensorLeftOp_finset_norm_sq_le Φ s u
    have h_summable : ∀ u v : Completion (H_A ⊗[ℂ] H_E),
        Summable (fun i => inner ℂ (tensorLeftOp (Φ.K i) H_E u) (tensorLeftOp (Φ.K i) H_E v)) := by
      intro u v
      refine Summable.of_norm ?_
      have hmaj : Summable (fun i =>
          (‖tensorLeftOp (Φ.K i) H_E u‖ ^ 2 + ‖tensorLeftOp (Φ.K i) H_E v‖ ^ 2) / 2) :=
        ((hnorm_sq_summable u).add (hnorm_sq_summable v)).div_const 2
      refine Summable.of_nonneg_of_le (fun _ => norm_nonneg _) (fun i => ?_) hmaj
      calc ‖inner ℂ (tensorLeftOp (Φ.K i) H_E u) (tensorLeftOp (Φ.K i) H_E v)‖
          ≤ ‖tensorLeftOp (Φ.K i) H_E u‖ * ‖tensorLeftOp (Φ.K i) H_E v‖ := norm_inner_le_norm _ _
        _ ≤ (‖tensorLeftOp (Φ.K i) H_E u‖ ^ 2 + ‖tensorLeftOp (Φ.K i) H_E v‖ ^ 2) / 2 := by
            nlinarith [sq_nonneg (‖tensorLeftOp (Φ.K i) H_E u‖ - ‖tensorLeftOp (Φ.K i) H_E v‖)]
    let L : Completion (H_A ⊗[ℂ] H_E) → Completion (H_A ⊗[ℂ] H_E) → ℂ :=
      fun u v => ∑' i, inner ℂ (tensorLeftOp (Φ.K i) H_E u) (tensorLeftOp (Φ.K i) H_E v)
    have hL_bound : ∀ u v, ‖L u v‖ ≤ ‖u‖ ^ 2 / 2 + ‖v‖ ^ 2 / 2 := by
      intro u v
      have hmaj : Summable (fun i =>
          (‖tensorLeftOp (Φ.K i) H_E u‖ ^ 2 + ‖tensorLeftOp (Φ.K i) H_E v‖ ^ 2) / 2) :=
        ((hnorm_sq_summable u).add (hnorm_sq_summable v)).div_const 2
      calc ‖L u v‖
          ≤ ∑' i, ‖inner ℂ (tensorLeftOp (Φ.K i) H_E u) (tensorLeftOp (Φ.K i) H_E v)‖ :=
            norm_tsum_le_tsum_norm (h_summable u v).norm
        _ ≤ ∑' i, (‖tensorLeftOp (Φ.K i) H_E u‖ ^ 2 + ‖tensorLeftOp (Φ.K i) H_E v‖ ^ 2) / 2 :=
            (h_summable u v).norm.tsum_le_tsum (fun i =>
              (norm_inner_le_norm _ _).trans (by
                nlinarith [sq_nonneg (‖tensorLeftOp (Φ.K i) H_E u‖ - ‖tensorLeftOp (Φ.K i) H_E v‖)]))
              hmaj
        _ = (∑' i, ‖tensorLeftOp (Φ.K i) H_E u‖ ^ 2) / 2 +
              (∑' i, ‖tensorLeftOp (Φ.K i) H_E v‖ ^ 2) / 2 := by
            rw [tsum_div_const, (hnorm_sq_summable u).tsum_add (hnorm_sq_summable v), add_div]
        _ ≤ ‖u‖ ^ 2 / 2 + ‖v‖ ^ 2 / 2 := by linarith [hnorm_sq_le u, hnorm_sq_le v]
    have hL_cs : ∀ u v, ‖L u v‖ ≤ ‖u‖ * ‖v‖ := by
      intro u v
      by_cases hu : u = 0
      · subst hu; simp [L]
      by_cases hv : v = 0
      · subst hv; simp [L]
      have hhu : 0 < ‖u‖ := norm_pos_iff.mpr hu
      have hhv : 0 < ‖v‖ := norm_pos_iff.mpr hv
      let t : ℝ := √(‖v‖ / ‖u‖)
      have ht : 0 < t := Real.sqrt_pos.mpr (div_pos hhv hhu)
      have hscale : L ((t : ℂ) • u) ((t⁻¹ : ℂ) • v) = L u v := by
        simp only [L, map_smul, inner_smul_left, inner_smul_right, Complex.conj_ofReal]
        congr 1; ext i
        have hmul : (t⁻¹ : ℂ) * (t : ℂ) = 1 := by exact_mod_cast inv_mul_cancel₀ ht.ne'
        rw [← mul_assoc, hmul, one_mul]
      rw [← hscale]
      refine (hL_bound ((t : ℂ) • u) ((t⁻¹ : ℂ) • v)).trans_eq ?_
      rw [norm_smul, norm_smul, Complex.norm_real, norm_inv, Complex.norm_real,
        Real.norm_of_nonneg ht.le]
      have ht2 : t ^ 2 = ‖v‖ / ‖u‖ := Real.sq_sqrt (div_pos hhv hhu).le
      rw [inv_mul_eq_div, div_pow, mul_pow, ht2]
      field_simp [hhu.ne', hhv.ne']
      ring
    have hL_sub : ∀ u v u' v', L u v - L u' v' = L (u - u') v + L u' (v - v') := by
      intro u v u' v'
      have hadd1 : L u v - L u' v = L (u - u') v := by
        simp only [L, map_sub, inner_sub_left]
        exact ((h_summable u v).tsum_sub (h_summable u' v)).symm
      have hadd2 : L u' v - L u' v' = L u' (v - v') := by
        simp only [L, map_sub, inner_sub_right]
        exact ((h_summable u' v).tsum_sub (h_summable u' v')).symm
      rw [← sub_add_sub_cancel (L u v) (L u' v) (L u' v'), hadd1, hadd2]
    have hL_cont : Continuous (fun p : Completion (H_A ⊗[ℂ] H_E) × Completion (H_A ⊗[ℂ] H_E) =>
        L p.1 p.2) := by
      rw [continuous_iff_continuousAt]
      intro ⟨u₀, v₀⟩
      rw [Metric.continuousAt_iff]
      intro ε hε
      let δ := min 1 (ε / (2 * (‖u₀‖ + ‖v₀‖ + 1)))
      have hδ : 0 < δ := lt_min one_pos (div_pos hε (by positivity))
      refine ⟨δ, hδ, fun {p} hp => ?_⟩
      rw [Prod.dist_eq, max_lt_iff] at hp
      rw [dist_eq_norm, hL_sub p.1 p.2 u₀ v₀]
      have h1 : ‖L (p.1 - u₀) p.2‖ ≤ ‖p.1 - u₀‖ * ‖p.2‖ := hL_cs _ _
      have h2 : ‖L u₀ (p.2 - v₀)‖ ≤ ‖u₀‖ * ‖p.2 - v₀‖ := hL_cs _ _
      have hp2 : ‖p.2‖ ≤ ‖v₀‖ + 1 := by
        calc ‖p.2‖ = ‖(p.2 - v₀) + v₀‖ := by simp
          _ ≤ ‖p.2 - v₀‖ + ‖v₀‖ := norm_add_le _ _
          _ ≤ δ + ‖v₀‖ := by rw [← dist_eq_norm]; linarith [hp.2]
          _ ≤ 1 + ‖v₀‖ := by linarith [min_le_left 1 (ε / (2 * (‖u₀‖ + ‖v₀‖ + 1)))]
          _ = ‖v₀‖ + 1 := add_comm _ _
      have hd1 : dist p.1 u₀ < ε / (2 * (‖u₀‖ + ‖v₀‖ + 1)) :=
        hp.1.trans_le (min_le_right _ _)
      have hd2 : dist p.2 v₀ < ε / (2 * (‖u₀‖ + ‖v₀‖ + 1)) :=
        hp.2.trans_le (min_le_right _ _)
      rw [dist_eq_norm] at hd1 hd2
      have hb1 : ‖p.1 - u₀‖ * ‖p.2‖ < ε / 2 := by
        calc ‖p.1 - u₀‖ * ‖p.2‖ ≤ ‖p.1 - u₀‖ * (‖v₀‖ + 1) :=
              mul_le_mul_of_nonneg_left hp2 (norm_nonneg _)
          _ < (ε / (2 * (‖u₀‖ + ‖v₀‖ + 1))) * (‖v₀‖ + 1) :=
              mul_lt_mul_of_pos_right hd1 (by positivity)
          _ ≤ ε / 2 := by
              rw [div_mul_eq_mul_div, div_le_div_iff₀ (by positivity) zero_lt_two]
              nlinarith [norm_nonneg u₀]
      have hb2 : ‖u₀‖ * ‖p.2 - v₀‖ < ε / 2 := by
        calc ‖u₀‖ * ‖p.2 - v₀‖ ≤ (‖u₀‖ + ‖v₀‖ + 1) * ‖p.2 - v₀‖ :=
              mul_le_mul_of_nonneg_right (by linarith [norm_nonneg v₀]) (norm_nonneg _)
          _ < (‖u₀‖ + ‖v₀‖ + 1) * (ε / (2 * (‖u₀‖ + ‖v₀‖ + 1))) :=
              mul_lt_mul_of_pos_left hd2 (by positivity)
          _ = ε / 2 := by field_simp
      calc ‖L (p.1 - u₀) p.2 + L u₀ (p.2 - v₀)‖
          ≤ ‖L (p.1 - u₀) p.2‖ + ‖L u₀ (p.2 - v₀)‖ := norm_add_le _ _
        _ ≤ ‖p.1 - u₀‖ * ‖p.2‖ + ‖u₀‖ * ‖p.2 - v₀‖ := add_le_add h1 h2
        _ < ε / 2 + ε / 2 := add_lt_add hb1 hb2
        _ = ε := add_halves ε
    have hL_eq : L z w = inner ℂ z w := by
      have hdense : DenseRange (fun p : (H_A ⊗[ℂ] H_E) × (H_A ⊗[ℂ] H_E) =>
          ((p.1 : Completion (H_A ⊗[ℂ] H_E)), (p.2 : Completion (H_A ⊗[ℂ] H_E)))) :=
        Completion.denseRange_coe.prodMap Completion.denseRange_coe
      have heq_fn : (fun p : Completion (H_A ⊗[ℂ] H_E) × Completion (H_A ⊗[ℂ] H_E) =>
          L p.1 p.2) = fun p => inner ℂ p.1 p.2 := by
        refine hdense.equalizer hL_cont continuous_inner ?_
        ext ⟨t₁, t₂⟩
        change L t₁ t₂ = inner ℂ (t₁ : Completion (H_A ⊗[ℂ] H_E)) t₂
        rw [Completion.inner_coe]
        refine (rTensor_hasSum_inner Φ t₁ t₂).tsum_eq.symm.trans ?_ |>.symm
        congr 1; ext i
        simp [tensorLeftOp, ContinuousLinearMap.completion_apply_coe, Completion.inner_coe]
      exact congrFun heq_fn (z, w)
    rw [← hL_eq]
    exact (h_summable z w).hasSum

/-- Complete positivity of Kraus channels on arbitrary ancilla extensions `Completion (H_A ⊗[ℂ] H_E)`:
for any mixed state `ρ` on `H_A ⊗̂ H_E`, `(Φ ⊗̂ id_E)(ρ)` is positive. -/
theorem krausApply_completely_positive (Φ : KrausChannel ℕ H_A H_B) (H_E : Type*)
    [NormedAddCommGroup H_E] [InnerProductSpace ℂ H_E] [CompleteSpace H_E]
    (ρ : StateMixture (Completion (H_A ⊗[ℂ] H_E))) :
    (krausApply (Φ.tensorId H_E) ρ).IsPositive :=
  krausApply_isPositive (Φ.tensorId H_E) ρ

/-- Complete positivity on any positive bounded operator `T` on `Completion (H_A ⊗[ℂ] H_E)`:
every finite Kraus partial sum `∑ i ∈ s, (K_i ⊗̂ I_E) ∘L T ∘L (K_i ⊗̂ I_E)†` is positive. -/
theorem krausApply_completely_positive_finset (Φ : KrausChannel ℕ H_A H_B) (H_E : Type*)
    [NormedAddCommGroup H_E] [InnerProductSpace ℂ H_E] [CompleteSpace H_E]
    {T : Completion (H_A ⊗[ℂ] H_E) →L[ℂ] Completion (H_A ⊗[ℂ] H_E)} (hT : T.IsPositive)
    (s : Finset ℕ) :
    (∑ i ∈ s, tensorLeftOp (Φ.K i) H_E ∘L T ∘L (tensorLeftOp (Φ.K i) H_E).adjoint).IsPositive :=
  ContinuousLinearMap.isPositive_sum s fun i _ => hT.conj_adjoint (tensorLeftOp (Φ.K i) H_E)

end CompletePositivity

section SpecialChannels

/-- Unitary channel `ρ ↦ U ρ U†` as a `KrausChannel ℕ H_A H_B`. -/
noncomputable def KrausChannel.ofUnitary {H_A H_B : Type*}
    [NormedAddCommGroup H_A] [InnerProductSpace ℂ H_A] [CompleteSpace H_A]
    [NormedAddCommGroup H_B] [InnerProductSpace ℂ H_B] [CompleteSpace H_B]
    (U : H_A ≃ₗᵢ[ℂ] H_B) : KrausChannel ℕ H_A H_B where
  K n := if n = 0 then (U : H_A →L[ℂ] H_B) else 0
  hsum x y := by
    have h : (fun n : ℕ => inner ℂ ((if n = 0 then (U : H_A →L[ℂ] H_B) else 0) x)
        ((if n = 0 then (U : H_A →L[ℂ] H_B) else 0) y)) =
        fun n : ℕ => if n = 0 then inner ℂ x y else 0 := by
      ext n
      by_cases hn : n = 0
      · subst hn; simp [U.inner_map_map]
      · simp [hn]
    rw [h]
    exact hasSum_ite_eq 0 (inner ℂ x y)

theorem krausApply_ofUnitary {H_A H_B : Type*}
    [NormedAddCommGroup H_A] [InnerProductSpace ℂ H_A] [CompleteSpace H_A]
    [NormedAddCommGroup H_B] [InnerProductSpace ℂ H_B] [CompleteSpace H_B]
    (U : H_A ≃ₗᵢ[ℂ] H_B) (ρ : StateMixture H_A) :
    krausApply (KrausChannel.ofUnitary U) ρ =
      (U : H_A →L[ℂ] H_B).comp ((stateOp ρ).comp (U.symm : H_B →L[ℂ] H_A)) := by
  ext x
  rw [krausApply_apply]
  have hadj : ContinuousLinearMap.adjoint (U : H_A →L[ℂ] H_B) = (U.symm : H_B →L[ℂ] H_A) :=
    U.adjoint_eq_symm
  have h : (fun n : ℕ => (KrausChannel.ofUnitary U).K n
      (stateOp ρ (((KrausChannel.ofUnitary U).K n).adjoint x))) =
      fun n : ℕ => if n = 0 then U (stateOp ρ (U.symm x)) else 0 := by
    ext n
    dsimp [KrausChannel.ofUnitary]
    by_cases hn : n = 0
    · subst hn; simp [hadj]
    · simp [hn]
  rw [h, tsum_ite_eq]
  rfl

/-- Non-selective Lüders projective measurement channel `ρ ↦ P_K ρ P_K + P_{Kᗮ} ρ P_{Kᗮ}`. -/
noncomputable def KrausChannel.ofLuders {H : Type*}
    [NormedAddCommGroup H] [InnerProductSpace ℂ H] [CompleteSpace H]
    (K : ClosedSubmodule ℂ H) : KrausChannel ℕ H H where
  K n := if n = 0 then K.toSubmodule.starProjection
    else if n = 1 then K.toSubmoduleᗮ.starProjection else 0
  hsum x y := by
    let g : ℕ → ℂ := fun n => inner ℂ
      ((if n = 0 then K.toSubmodule.starProjection
        else if n = 1 then K.toSubmoduleᗮ.starProjection else 0) x)
      ((if n = 0 then K.toSubmodule.starProjection
        else if n = 1 then K.toSubmoduleᗮ.starProjection else 0) y)
    change HasSum g (inner ℂ x y)
    have hzero : ∀ n ∉ ({0, 1} : Finset ℕ), g n = 0 := fun n hn => by
      simp only [Finset.mem_insert, Finset.mem_singleton, not_or] at hn
      simp [g, hn.1, hn.2]
    have hK : g 0 = inner ℂ x (K.toSubmodule.starProjection y) := by
      simp only [g, ↓reduceIte]
      have hidem : K.toSubmodule.starProjection (K.toSubmodule.starProjection y) =
          K.toSubmodule.starProjection y :=
        Submodule.starProjection_eq_self_iff.mpr (K.toSubmodule.starProjection_apply_mem y)
      calc inner ℂ (K.toSubmodule.starProjection x) (K.toSubmodule.starProjection y)
          = inner ℂ x (K.toSubmodule.starProjection (K.toSubmodule.starProjection y)) :=
            K.toSubmodule.inner_starProjection_left_eq_right x (K.toSubmodule.starProjection y)
        _ = inner ℂ x (K.toSubmodule.starProjection y) := by rw [hidem]
    have hKo : g 1 = inner ℂ x (K.toSubmoduleᗮ.starProjection y) := by
      simp only [g, one_ne_zero, ↓reduceIte]
      have hidem : K.toSubmoduleᗮ.starProjection (K.toSubmoduleᗮ.starProjection y) =
          K.toSubmoduleᗮ.starProjection y :=
        Submodule.starProjection_eq_self_iff.mpr (K.toSubmoduleᗮ.starProjection_apply_mem y)
      calc inner ℂ (K.toSubmoduleᗮ.starProjection x) (K.toSubmoduleᗮ.starProjection y)
          = inner ℂ x (K.toSubmoduleᗮ.starProjection (K.toSubmoduleᗮ.starProjection y)) :=
            K.toSubmoduleᗮ.inner_starProjection_left_eq_right x (K.toSubmoduleᗮ.starProjection y)
        _ = inner ℂ x (K.toSubmoduleᗮ.starProjection y) := by rw [hidem]
    have hsum_val : ∑ n ∈ ({0, 1} : Finset ℕ), g n = inner ℂ x y := by
      have h01 : (0 : ℕ) ∉ ({1} : Finset ℕ) := by decide
      rw [Finset.sum_insert h01, Finset.sum_singleton, hK, hKo, ← inner_add_right,
        K.toSubmodule.starProjection_add_starProjection_orthogonal y]
    rw [← hsum_val]
    exact hasSum_sum_of_ne_finset_zero hzero

theorem krausApply_ofLuders {H : Type*}
    [NormedAddCommGroup H] [InnerProductSpace ℂ H] [CompleteSpace H]
    (K : ClosedSubmodule ℂ H) (ρ : StateMixture H) :
    krausApply (KrausChannel.ofLuders K) ρ =
      K.toSubmodule.starProjection.comp ((stateOp ρ).comp K.toSubmodule.starProjection) +
      K.toSubmoduleᗮ.starProjection.comp ((stateOp ρ).comp K.toSubmoduleᗮ.starProjection) := by
  ext x
  rw [krausApply_apply]
  let g : ℕ → H := fun n => (KrausChannel.ofLuders K).K n
    (stateOp ρ (((KrausChannel.ofLuders K).K n).adjoint x))
  have hzero : ∀ n ∉ ({0, 1} : Finset ℕ), g n = 0 := fun n hn => by
    simp only [Finset.mem_insert, Finset.mem_singleton, not_or] at hn
    simp [g, KrausChannel.ofLuders, hn.1, hn.2]
  rw [tsum_eq_sum hzero]
  have h01 : (0 : ℕ) ∉ ({1} : Finset ℕ) := by decide
  rw [Finset.sum_insert h01, Finset.sum_singleton]
  have hsa1 : K.toSubmodule.starProjection.adjoint = K.toSubmodule.starProjection := by
    rw [← ContinuousLinearMap.star_eq_adjoint, (isSelfAdjoint_starProjection (U := K.toSubmodule)).star_eq]
  have hsa2 : K.toSubmoduleᗮ.starProjection.adjoint = K.toSubmoduleᗮ.starProjection := by
    rw [← ContinuousLinearMap.star_eq_adjoint,
      (isSelfAdjoint_starProjection (U := K.toSubmoduleᗮ)).star_eq]
  simp [g, KrausChannel.ofLuders, hsa1, hsa2]

end SpecialChannels

section StinespringDilation

variable {H_A H_B H_E : Type*}
  [NormedAddCommGroup H_A] [InnerProductSpace ℂ H_A] [CompleteSpace H_A]
  [NormedAddCommGroup H_B] [InnerProductSpace ℂ H_B] [CompleteSpace H_B]
  [NormedAddCommGroup H_E] [InnerProductSpace ℂ H_E] [CompleteSpace H_E]

private noncomputable def stinespringEmbed (H_B : Type*) [NormedAddCommGroup H_B]
    [InnerProductSpace ℂ H_B] (e : HilbertBasis ℕ ℂ H_E) (j : ℕ) :
    H_B →ₗᵢ[ℂ] Completion (H_B ⊗[ℂ] H_E) where
  toFun y := tensorPure y (e j)
  map_add' y₁ y₂ := tensorPure_add_left y₁ y₂ (e j)
  map_smul' c y := tensorPure_smul_left c y (e j)
  norm_map' y := by
    dsimp
    rw [norm_tensorPure, e.orthonormal.1 j, mul_one]

private noncomputable def stinespringOp (V : H_A →ₗᵢ[ℂ] Completion (H_B ⊗[ℂ] H_E))
    (e : HilbertBasis ℕ ℂ H_E) (j : ℕ) : H_A →L[ℂ] H_B :=
  (stinespringEmbed H_B e j).toContinuousLinearMap.adjoint.comp V.toContinuousLinearMap

omit [CompleteSpace H_A] [CompleteSpace H_E] in
private lemma stinespringOp_inner (V : H_A →ₗᵢ[ℂ] Completion (H_B ⊗[ℂ] H_E))
    (e : HilbertBasis ℕ ℂ H_E) (j : ℕ) (x : H_A) (y : H_B) :
    inner ℂ y (stinespringOp V e j x) = inner ℂ (tensorPure y (e j)) (V x) := by
  simp [stinespringOp, ContinuousLinearMap.adjoint_inner_right, stinespringEmbed]

omit [CompleteSpace H_E] in
private lemma stinespringEmbed_adjoint_tensorPure (H_B : Type*) [NormedAddCommGroup H_B]
    [InnerProductSpace ℂ H_B] [CompleteSpace H_B] (e : HilbertBasis ℕ ℂ H_E) (j : ℕ)
    (b : H_B) (f : H_E) :
    (stinespringEmbed H_B e j).toContinuousLinearMap.adjoint (tensorPure b f) =
      inner ℂ (e j) f • b := by
  refine ext_inner_left ℂ fun y => ?_
  rw [ContinuousLinearMap.adjoint_inner_right, LinearIsometry.coe_toContinuousLinearMap]
  change inner ℂ (tensorPure y (e j)) (tensorPure b f) = inner ℂ y (inner ℂ (e j) f • b)
  rw [inner_tensorPure, inner_smul_right, mul_comm]

omit [CompleteSpace H_E] in
private lemma stinespringEmbed_adjoint_comp_tensorLeftOp (H_B : Type*) [NormedAddCommGroup H_B]
    [InnerProductSpace ℂ H_B] [CompleteSpace H_B] (e : HilbertBasis ℕ ℂ H_E) (j : ℕ)
    (B : H_B →L[ℂ] H_B) :
    (stinespringEmbed H_B e j).toContinuousLinearMap.adjoint.comp (tensorLeftOp B H_E) =
      B.comp (stinespringEmbed H_B e j).toContinuousLinearMap.adjoint := by
  ext z
  refine dense_span_tensorPure.induction ?_
    (isClosed_eq ((stinespringEmbed H_B e j).toContinuousLinearMap.adjoint.continuous.comp
      (tensorLeftOp B H_E).continuous)
      (B.continuous.comp (stinespringEmbed H_B e j).toContinuousLinearMap.adjoint.continuous)) z
  intro w hw
  induction hw using Submodule.span_induction with
  | mem u hu =>
    obtain ⟨⟨b, f⟩, rfl⟩ := hu
    simp only [ContinuousLinearMap.comp_apply, tensorLeftOp_tensorPure,
      stinespringEmbed_adjoint_tensorPure, map_smul]
  | zero => simp
  | add a b _ _ ha hb => simp only [map_add, ha, hb]
  | smul c a _ ha => simp only [map_smul, ha]

private noncomputable def stinespringProj (H_B : Type*) [NormedAddCommGroup H_B]
    [InnerProductSpace ℂ H_B] [CompleteSpace H_B] (e : HilbertBasis ℕ ℂ H_E) (j : ℕ) :
    Completion (H_B ⊗[ℂ] H_E) →L[ℂ] Completion (H_B ⊗[ℂ] H_E) :=
  (stinespringEmbed H_B e j).toContinuousLinearMap.comp
    (stinespringEmbed H_B e j).toContinuousLinearMap.adjoint

omit [CompleteSpace H_E] in
private lemma stinespringProj_adjoint (H_B : Type*) [NormedAddCommGroup H_B]
    [InnerProductSpace ℂ H_B] [CompleteSpace H_B] (e : HilbertBasis ℕ ℂ H_E) (j : ℕ) :
    (stinespringProj H_B e j).adjoint = stinespringProj H_B e j := by
  simp [stinespringProj, ContinuousLinearMap.adjoint_comp]

omit [CompleteSpace H_E] in
private lemma stinespringEmbed_adjoint_comp_self (H_B : Type*) [NormedAddCommGroup H_B]
    [InnerProductSpace ℂ H_B] [CompleteSpace H_B] (e : HilbertBasis ℕ ℂ H_E) (j k : ℕ) :
    (stinespringEmbed H_B e j).toContinuousLinearMap.adjoint.comp
      (stinespringEmbed H_B e k).toContinuousLinearMap =
      if j = k then ContinuousLinearMap.id ℂ H_B else 0 := by
  ext y
  refine ext_inner_left ℂ fun y' => ?_
  rw [ContinuousLinearMap.comp_apply, ContinuousLinearMap.adjoint_inner_right]
  change inner ℂ (tensorPure y' (e j)) (tensorPure y (e k)) = _
  rw [inner_tensorPure]
  by_cases hjk : j = k
  · subst hjk
    simp [e.orthonormal.1 j]
  · simp [hjk, orthonormal_iff_ite.mp e.orthonormal j k]

omit [CompleteSpace H_E] in
private lemma stinespringProj_comp (H_B : Type*) [NormedAddCommGroup H_B]
    [InnerProductSpace ℂ H_B] [CompleteSpace H_B] (e : HilbertBasis ℕ ℂ H_E) (j k : ℕ) :
    stinespringProj H_B e j ∘L stinespringProj H_B e k =
      if j = k then stinespringProj H_B e k else 0 := by
  dsimp [stinespringProj]
  rw [ContinuousLinearMap.comp_assoc, ← ContinuousLinearMap.comp_assoc
    (stinespringEmbed H_B e j).toContinuousLinearMap.adjoint,
    stinespringEmbed_adjoint_comp_self]
  by_cases hjk : j = k
  · subst hjk; simp
  · simp [hjk]

omit [CompleteSpace H_E] in
private lemma stinespringProj_finset_norm_le (H_B : Type*) [NormedAddCommGroup H_B]
    [InnerProductSpace ℂ H_B] [CompleteSpace H_B] (e : HilbertBasis ℕ ℂ H_E) (s : Finset ℕ)
    (u : Completion (H_B ⊗[ℂ] H_E)) :
    ‖∑ j ∈ s, stinespringProj H_B e j u‖ ≤ ‖u‖ := by
  let v := ∑ j ∈ s, stinespringProj H_B e j u
  have hortho : inner ℂ (u - v) v = 0 := by
    have h1 : inner ℂ u v = ∑ k ∈ s, inner ℂ u (stinespringProj H_B e k u) := by
      simp [v, inner_sum]
    have h2 : inner ℂ v v = ∑ k ∈ s, inner ℂ u (stinespringProj H_B e k u) := by
      calc inner ℂ v v
          = ∑ k ∈ s, inner ℂ v (stinespringProj H_B e k u) := by simp only [v, inner_sum]
        _ = ∑ k ∈ s, ∑ j ∈ s,
              inner ℂ (stinespringProj H_B e j u) (stinespringProj H_B e k u) := by
            refine Finset.sum_congr rfl fun k _ => ?_
            simp only [v, sum_inner]
        _ = ∑ k ∈ s, inner ℂ u (stinespringProj H_B e k u) := by
            refine Finset.sum_congr rfl fun k hk => ?_
            have hterm : ∀ j ∈ s,
                inner ℂ (stinespringProj H_B e j u) (stinespringProj H_B e k u) =
                  if j = k then inner ℂ u (stinespringProj H_B e k u) else 0 := fun j _ => by
              rw [← ContinuousLinearMap.adjoint_inner_right, stinespringProj_adjoint,
                ← ContinuousLinearMap.comp_apply, stinespringProj_comp]
              split_ifs <;> simp
            rw [Finset.sum_congr rfl hterm, Finset.sum_ite_eq']
            simp only [hk, ↓reduceIte]
    rw [inner_sub_left, h1, h2, sub_self]
  have hpyth := norm_add_sq_eq_norm_sq_add_norm_sq_of_inner_eq_zero (u - v) v hortho
  rw [sub_add_cancel] at hpyth
  simp only [← sq] at hpyth
  have hsq : ‖v‖ ^ 2 ≤ ‖u‖ ^ 2 := by
    rw [hpyth]; linarith [sq_nonneg ‖u - v‖]
  exact (sq_le_sq₀ (norm_nonneg v) (norm_nonneg u)).mp hsq

omit [CompleteSpace H_B] [CompleteSpace H_E] in
private noncomputable def stinespringRightMap (b : H_B) :
    H_E →L[ℂ] Completion (H_B ⊗[ℂ] H_E) where
  toFun y := tensorPure b y
  map_add' y₁ y₂ := tensorPure_add_right b y₁ y₂
  map_smul' c y := tensorPure_smul_right c b y
  cont := by
    have hlin : IsBoundedLinearMap ℂ (fun y : H_E => tensorPure b y) :=
      { map_add := fun y₁ y₂ => tensorPure_add_right b y₁ y₂
        map_smul := fun c y => tensorPure_smul_right c b y
        bound := ⟨‖b‖ + 1, by positivity, fun y => by
          rw [norm_tensorPure]
          nlinarith [norm_nonneg y]⟩ }
    exact hlin.continuous

omit [CompleteSpace H_E] in
private lemma stinespringProj_span_hasSum (H_B : Type*) [NormedAddCommGroup H_B]
    [InnerProductSpace ℂ H_B] [CompleteSpace H_B] (e : HilbertBasis ℕ ℂ H_E)
    {z : Completion (H_B ⊗[ℂ] H_E)}
    (hz : z ∈ Submodule.span ℂ (Set.range fun p : H_B × H_E => tensorPure p.1 p.2)) :
    HasSum (fun j => stinespringProj H_B e j z) z := by
  induction hz using Submodule.span_induction with
  | mem u hu =>
    obtain ⟨⟨b, f⟩, rfl⟩ := hu
    have h_eq : (fun j => stinespringProj H_B e j (tensorPure b f)) =
        fun j => stinespringRightMap b (e.repr f j • e j) := by
      ext j
      change (stinespringEmbed H_B e j)
        ((stinespringEmbed H_B e j).toContinuousLinearMap.adjoint (tensorPure b f)) = _
      rw [stinespringEmbed_adjoint_tensorPure]
      simp [stinespringEmbed, stinespringRightMap, e.repr_apply_apply]
    rw [h_eq]
    exact (e.hasSum_repr f).mapL (stinespringRightMap b)
  | zero => simp [hasSum_zero]
  | add a b _ _ ha hb => simpa only [map_add] using ha.add hb
  | smul c a _ ha => simpa only [map_smul] using ha.const_smul c

private lemma hasSum_of_dense_subspace_bound {G : Type*} [NormedAddCommGroup G] [NormedSpace ℂ G]
    (P : ℕ → G →L[ℂ] G) (S : Submodule ℂ G) (hS_dense : Dense (S : Set G))
    (hbound : ∀ (s : Finset ℕ) (u : G), ‖∑ j ∈ s, P j u‖ ≤ ‖u‖)
    (hS_sum : ∀ z ∈ S, HasSum (fun j => P j z) z) (w : G) :
    HasSum (fun j => P j w) w := by
  rw [HasSum, SummationFilter.unconditional_filter, Metric.tendsto_atTop]
  intro ε hε
  have hw_mem : w ∈ closure (S : Set G) := by
    rw [hS_dense.closure_eq]; exact Set.mem_univ w
  obtain ⟨z, hz_mem, hz_dist⟩ := Metric.mem_closure_iff.mp hw_mem (ε / 3) (by positivity)
  rw [SetLike.mem_coe] at hz_mem
  rw [dist_eq_norm] at hz_dist
  have hS_tend := hS_sum z hz_mem
  rw [HasSum, SummationFilter.unconditional_filter, Metric.tendsto_atTop] at hS_tend
  obtain ⟨s₀, hs₀⟩ := hS_tend (ε / 3) (by positivity)
  refine ⟨s₀, fun s hs => ?_⟩
  rw [dist_eq_norm]
  have h1 : ∑ j ∈ s, P j w - w =
      (∑ j ∈ s, P j (w - z)) + (∑ j ∈ s, P j z - z) - (w - z) := by
    simp only [map_sub, Finset.sum_sub_distrib, sub_add_sub_cancel, sub_sub_sub_cancel_right]
  rw [h1]
  have hA : ‖∑ j ∈ s, P j (w - z)‖ ≤ ‖w - z‖ := hbound s (w - z)
  have hB : ‖∑ j ∈ s, P j z - z‖ < ε / 3 := by
    simpa [dist_eq_norm] using hs₀ s hs
  calc ‖(∑ j ∈ s, P j (w - z)) + (∑ j ∈ s, P j z - z) - (w - z)‖
      ≤ ‖∑ j ∈ s, P j (w - z)‖ + ‖∑ j ∈ s, P j z - z‖ + ‖w - z‖ :=
        (norm_sub_le _ _).trans (add_le_add (norm_add_le _ _) le_rfl)
    _ < ‖w - z‖ + ε / 3 + ‖w - z‖ := by linarith only [hA, hB]
    _ < ε / 3 + ε / 3 + ε / 3 := by linarith only [hz_dist]
    _ = ε := by ring

omit [CompleteSpace H_E] in
private lemma stinespringProj_hasSum (H_B : Type*) [NormedAddCommGroup H_B]
    [InnerProductSpace ℂ H_B] [CompleteSpace H_B] (e : HilbertBasis ℕ ℂ H_E)
    (w : Completion (H_B ⊗[ℂ] H_E)) :
    HasSum (fun j : ℕ =>
      (stinespringEmbed H_B e j).toContinuousLinearMap
        ((stinespringEmbed H_B e j).toContinuousLinearMap.adjoint w)) w :=
  hasSum_of_dense_subspace_bound (stinespringProj H_B e)
    (Submodule.span ℂ (Set.range fun p : H_B × H_E => tensorPure p.1 p.2))
    (dense_span_tensorPure (E := H_B) (F := H_E))
    (stinespringProj_finset_norm_le H_B e)
    (fun _ hz => stinespringProj_span_hasSum H_B e hz) w

omit [CompleteSpace H_A] [CompleteSpace H_E] in
theorem stinespringOp_expectation_hasSum (V : H_A →ₗᵢ[ℂ] Completion (H_B ⊗[ℂ] H_E))
    (e : HilbertBasis ℕ ℂ H_E) (B : H_B →L[ℂ] H_B) (x y : H_A) :
    HasSum (fun j => inner ℂ (stinespringOp V e j x) (B (stinespringOp V e j y)))
      (inner ℂ (V x) (tensorLeftOp B H_E (V y))) := by
  have h := (stinespringProj_hasSum H_B e (tensorLeftOp B H_E (V y))).mapL (innerSL ℂ (V x))
  simp only [innerSL_apply_apply] at h
  refine h.congr_fun fun j => ?_
  symm
  calc inner ℂ (V x) ((stinespringEmbed H_B e j).toContinuousLinearMap
        ((stinespringEmbed H_B e j).toContinuousLinearMap.adjoint (tensorLeftOp B H_E (V y))))
      = inner ℂ ((stinespringEmbed H_B e j).toContinuousLinearMap.adjoint (V x))
          ((stinespringEmbed H_B e j).toContinuousLinearMap.adjoint (tensorLeftOp B H_E (V y))) :=
        (ContinuousLinearMap.adjoint_inner_left _ _ _).symm
    _ = inner ℂ (stinespringOp V e j x)
          (((stinespringEmbed H_B e j).toContinuousLinearMap.adjoint.comp (tensorLeftOp B H_E)) (V y)) := rfl
    _ = inner ℂ (stinespringOp V e j x) (B (stinespringOp V e j y)) := by
        rw [stinespringEmbed_adjoint_comp_tensorLeftOp]; rfl

omit [CompleteSpace H_E] in
/-- Stinespring-to-Kraus theorem: any isometry `V : H_A →ₗᵢ[ℂ] Completion (H_B ⊗[ℂ] H_E)`
together with a Hilbert basis `e` of `H_E` induces a `KrausChannel ℕ H_A H_B`. -/
noncomputable def stinespringToKraus (V : H_A →ₗᵢ[ℂ] Completion (H_B ⊗[ℂ] H_E))
    (e : HilbertBasis ℕ ℂ H_E) : KrausChannel ℕ H_A H_B where
  K := stinespringOp V e
  hsum x y := by
    have h := stinespringOp_expectation_hasSum V e (ContinuousLinearMap.id ℂ H_B) x y
    simpa [tensorLeftOp_id, V.inner_map_map] using h

omit [CompleteSpace H_E] in
theorem stinespringToKraus_inner (V : H_A →ₗᵢ[ℂ] Completion (H_B ⊗[ℂ] H_E))
    (e : HilbertBasis ℕ ℂ H_E) (j : ℕ) (x : H_A) (y : H_B) :
    inner ℂ y ((stinespringToKraus V e).K j x) = inner ℂ (tensorPure y (e j)) (V x) :=
  stinespringOp_inner V e j x y

omit [CompleteSpace H_E] in
theorem stinespringToKraus_expectation_hasSum (V : H_A →ₗᵢ[ℂ] Completion (H_B ⊗[ℂ] H_E))
    (e : HilbertBasis ℕ ℂ H_E) (B : H_B →L[ℂ] H_B) (x y : H_A) :
    HasSum (fun j => inner ℂ ((stinespringToKraus V e).K j x)
        (B ((stinespringToKraus V e).K j y)))
      (inner ℂ (V x) (tensorLeftOp B H_E (V y))) :=
  stinespringOp_expectation_hasSum V e B x y

omit [CompleteSpace H_E] in
theorem stinespringToKraus_expectation (V : H_A →ₗᵢ[ℂ] Completion (H_B ⊗[ℂ] H_E))
    (e : HilbertBasis ℕ ℂ H_E) (B : H_B →L[ℂ] H_B) (x : H_A) :
    ∑' j, inner ℂ ((stinespringToKraus V e).K j x) (B ((stinespringToKraus V e).K j x)) =
      inner ℂ (V x) (tensorLeftOp B H_E (V x)) :=
  (stinespringToKraus_expectation_hasSum V e B x x).tsum_eq

end StinespringDilation

end KrausChannels

end DotProduct.QuantumInfo
