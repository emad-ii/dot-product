import QuantumInfo.Basic

/-!
# Tensor Operators, Partial Trace, Purification, and No-Signaling

Formalizes bounded tensor product operators `tensorCLM` on completed Hilbert tensor products
`UniformSpace.Completion (H_A ⊗[ℂ] H_B)`, the partial trace `partialTraceB` over `H_B`, its
basis independence, positivity, unit trace, expectation identity, uniqueness from marginal
consistency (both ray-weight polarization and basis-trace projection Sum Rule), canonical
purification `purifyVec` with unitary freedom, and no-signaling under local unitaries and
non-selective Lüders measurements.
-/

namespace DotProduct.QuantumInfo

open Submodule UniformSpace
open scoped InnerProductSpace TensorProduct Topology

section TensorCLM

section General

variable {E F G H : Type*}
  [NormedAddCommGroup E] [InnerProductSpace ℂ E]
  [NormedAddCommGroup F] [InnerProductSpace ℂ F]
  [NormedAddCommGroup G] [InnerProductSpace ℂ G]
  [NormedAddCommGroup H] [InnerProductSpace ℂ H]

/-- Extension principle on `Completion (E ⊗[ℂ] F)`: two continuous linear maps into a normed
space agree if they agree on all elementary tensors `tensorPure x y`. -/
theorem completion_tensor_ext {Z : Type*} [NormedAddCommGroup Z] [NormedSpace ℂ Z]
    {f g : Completion (E ⊗[ℂ] F) →L[ℂ] Z}
    (h : ∀ (x : E) (y : F), f (tensorPure x y) = g (tensorPure x y)) : f = g :=
  ContinuousLinearMap.ext_on dense_span_tensorPure (by
    rintro _ ⟨⟨x, y⟩, rfl⟩
    exact h x y)

/-- Bounded tensor product of continuous linear maps `A : E →L[ℂ] G` and `B : F →L[ℂ] H` lifted
to the completed Hilbert tensor product `Completion (E ⊗[ℂ] F) →L[ℂ] Completion (G ⊗[ℂ] H)`. -/
noncomputable def tensorCLM (A : E →L[ℂ] G) (B : F →L[ℂ] H) :
    Completion (E ⊗[ℂ] F) →L[ℂ] Completion (G ⊗[ℂ] H) :=
  (TensorProduct.mapL A B).completion

@[simp]
theorem tensorCLM_tensorPure (A : E →L[ℂ] G) (B : F →L[ℂ] H) (x : E) (y : F) :
    tensorCLM A B (tensorPure x y) = tensorPure (A x) (B y) := by
  rw [tensorCLM, tensorPure, ContinuousLinearMap.completion_apply_coe, TensorProduct.mapL_tmul,
    tensorPure]

theorem norm_tensorCLM_apply_le (A : E →L[ℂ] G) (B : F →L[ℂ] H)
    (z : Completion (E ⊗[ℂ] F)) :
    ‖tensorCLM A B z‖ ≤ (‖A‖ * ‖B‖) * ‖z‖ := by
  refine Completion.induction_on z
    (isClosed_le (by fun_prop) (by fun_prop)) fun t => ?_
  rw [tensorCLM, ContinuousLinearMap.completion_apply_coe, Completion.norm_coe, Completion.norm_coe]
  calc ‖TensorProduct.mapL A B t‖
      ≤ ‖TensorProduct.mapL A B‖ * ‖t‖ := (TensorProduct.mapL A B).le_opNorm t
    _ ≤ (‖A‖ * ‖B‖) * ‖t‖ := by
        gcongr
        exact TensorProduct.norm_mapL_le A B

theorem norm_tensorCLM_le (A : E →L[ℂ] G) (B : F →L[ℂ] H) :
    ‖tensorCLM A B‖ ≤ ‖A‖ * ‖B‖ :=
  ContinuousLinearMap.opNorm_le_bound _ (by positivity) (norm_tensorCLM_apply_le A B)

@[simp]
theorem tensorCLM_id :
    tensorCLM (ContinuousLinearMap.id ℂ E) (ContinuousLinearMap.id ℂ F) =
      ContinuousLinearMap.id ℂ (Completion (E ⊗[ℂ] F)) :=
  completion_tensor_ext fun x y => by simp

@[simp]
theorem tensorCLM_zero_left (B : F →L[ℂ] H) :
    tensorCLM (0 : E →L[ℂ] G) B = 0 :=
  completion_tensor_ext fun x y => by
    simp [tensorPure, TensorProduct.zero_tmul, Completion.coe_zero]

@[simp]
theorem tensorCLM_zero_right (A : E →L[ℂ] G) :
    tensorCLM A (0 : F →L[ℂ] H) = 0 :=
  completion_tensor_ext fun x y => by
    simp [tensorPure, TensorProduct.tmul_zero, Completion.coe_zero]

theorem tensorCLM_add_left (A₁ A₂ : E →L[ℂ] G) (B : F →L[ℂ] H) :
    tensorCLM (A₁ + A₂) B = tensorCLM A₁ B + tensorCLM A₂ B :=
  completion_tensor_ext fun x y => by
    simp [tensorPure_add_left]

theorem tensorCLM_add_right (A : E →L[ℂ] G) (B₁ B₂ : F →L[ℂ] H) :
    tensorCLM A (B₁ + B₂) = tensorCLM A B₁ + tensorCLM A B₂ :=
  completion_tensor_ext fun x y => by
    simp [tensorPure_add_right]

theorem tensorCLM_smul_left (c : ℂ) (A : E →L[ℂ] G) (B : F →L[ℂ] H) :
    tensorCLM (c • A) B = c • tensorCLM A B :=
  completion_tensor_ext fun x y => by
    simp [tensorPure_smul_left]

theorem tensorCLM_smul_right (c : ℂ) (A : E →L[ℂ] G) (B : F →L[ℂ] H) :
    tensorCLM A (c • B) = c • tensorCLM A B :=
  completion_tensor_ext fun x y => by
    simp [tensorPure_smul_right]

theorem tensorCLM_comp {E' F' : Type*}
    [NormedAddCommGroup E'] [InnerProductSpace ℂ E']
    [NormedAddCommGroup F'] [InnerProductSpace ℂ F']
    (A₁ : G →L[ℂ] E') (A₂ : E →L[ℂ] G) (B₁ : H →L[ℂ] F') (B₂ : F →L[ℂ] H) :
    tensorCLM (A₁.comp A₂) (B₁.comp B₂) = (tensorCLM A₁ B₁).comp (tensorCLM A₂ B₂) :=
  completion_tensor_ext fun x y => by simp

theorem tensorCLM_isIdempotentElem {A : E →L[ℂ] E} {B : F →L[ℂ] F}
    (hA : IsIdempotentElem A) (hB : IsIdempotentElem B) :
    IsIdempotentElem (tensorCLM A B) := by
  change (tensorCLM A B).comp (tensorCLM A B) = tensorCLM A B
  rw [← tensorCLM_comp]
  have hA' : A.comp A = A := hA
  have hB' : B.comp B = B := hB
  rw [hA', hB']

/-- Tensor product of two linear isometric equivalences lifted to `Completion (E ⊗[ℂ] F)`. -/
noncomputable def tensorCLM_unitary (U_A : E ≃ₗᵢ[ℂ] G) (U_B : F ≃ₗᵢ[ℂ] H) :
    Completion (E ⊗[ℂ] F) ≃ₗᵢ[ℂ] Completion (G ⊗[ℂ] H) where
  toLinearEquiv :=
    { toFun := tensorCLM U_A.toLinearIsometry.toContinuousLinearMap
        U_B.toLinearIsometry.toContinuousLinearMap
      invFun := tensorCLM U_A.symm.toLinearIsometry.toContinuousLinearMap
        U_B.symm.toLinearIsometry.toContinuousLinearMap
      left_inv := fun z => by
        have hcomp :
            (tensorCLM U_A.symm.toLinearIsometry.toContinuousLinearMap
                U_B.symm.toLinearIsometry.toContinuousLinearMap).comp
              (tensorCLM U_A.toLinearIsometry.toContinuousLinearMap
                U_B.toLinearIsometry.toContinuousLinearMap) =
              ContinuousLinearMap.id ℂ (Completion (E ⊗[ℂ] F)) := by
          rw [← tensorCLM_comp]
          have hA : U_A.symm.toLinearIsometry.toContinuousLinearMap.comp
              U_A.toLinearIsometry.toContinuousLinearMap =
              ContinuousLinearMap.id ℂ E := by ext x; simp
          have hB : U_B.symm.toLinearIsometry.toContinuousLinearMap.comp
              U_B.toLinearIsometry.toContinuousLinearMap =
              ContinuousLinearMap.id ℂ F := by ext y; simp
          rw [hA, hB, tensorCLM_id]
        exact DFunLike.congr_fun hcomp z
      right_inv := fun z => by
        have hcomp :
            (tensorCLM U_A.toLinearIsometry.toContinuousLinearMap
                U_B.toLinearIsometry.toContinuousLinearMap).comp
              (tensorCLM U_A.symm.toLinearIsometry.toContinuousLinearMap
                U_B.symm.toLinearIsometry.toContinuousLinearMap) =
              ContinuousLinearMap.id ℂ (Completion (G ⊗[ℂ] H)) := by
          rw [← tensorCLM_comp]
          have hA : U_A.toLinearIsometry.toContinuousLinearMap.comp
              U_A.symm.toLinearIsometry.toContinuousLinearMap =
              ContinuousLinearMap.id ℂ G := by ext x; simp
          have hB : U_B.toLinearIsometry.toContinuousLinearMap.comp
              U_B.symm.toLinearIsometry.toContinuousLinearMap =
              ContinuousLinearMap.id ℂ H := by ext y; simp
          rw [hA, hB, tensorCLM_id]
        exact DFunLike.congr_fun hcomp z
      map_add' := fun x y => map_add _ x y
      map_smul' := fun c x => map_smul _ c x }
  norm_map' := fun z => by
    refine Completion.induction_on z
      (isClosed_eq (ContinuousLinearMap.continuous _).norm continuous_norm) fun t => ?_
    change ‖(TensorProduct.mapL U_A.toLinearIsometry.toContinuousLinearMap
        U_B.toLinearIsometry.toContinuousLinearMap).completion
        (t : Completion (E ⊗[ℂ] F))‖ = ‖(t : Completion (E ⊗[ℂ] F))‖
    rw [ContinuousLinearMap.completion_apply_coe, Completion.norm_coe, Completion.norm_coe,
      TensorProduct.mapL_apply]
    exact TensorProduct.norm_map U_A.toLinearIsometry U_B.toLinearIsometry t

@[simp]
theorem tensorCLM_unitary_apply (U_A : E ≃ₗᵢ[ℂ] G) (U_B : F ≃ₗᵢ[ℂ] H)
    (z : Completion (E ⊗[ℂ] F)) :
    tensorCLM_unitary U_A U_B z =
      tensorCLM U_A.toLinearIsometry.toContinuousLinearMap
        U_B.toLinearIsometry.toContinuousLinearMap z :=
  rfl

@[simp]
theorem tensorCLM_unitary_toContinuousLinearMap (U_A : E ≃ₗᵢ[ℂ] G) (U_B : F ≃ₗᵢ[ℂ] H) :
    (tensorCLM_unitary U_A U_B).toLinearIsometry.toContinuousLinearMap =
      tensorCLM U_A.toLinearIsometry.toContinuousLinearMap
        U_B.toLinearIsometry.toContinuousLinearMap :=
  rfl

@[simp]
theorem tensorCLM_unitary_symm (U_A : E ≃ₗᵢ[ℂ] G) (U_B : F ≃ₗᵢ[ℂ] H) :
    (tensorCLM_unitary U_A U_B).symm = tensorCLM_unitary U_A.symm U_B.symm :=
  rfl

@[simp]
theorem tensorCLM_unitary_tensorPure (U_A : E ≃ₗᵢ[ℂ] G) (U_B : F ≃ₗᵢ[ℂ] H) (x : E) (y : F) :
    tensorCLM_unitary U_A U_B (tensorPure x y) = tensorPure (U_A x) (U_B y) :=
  tensorCLM_tensorPure U_A.toLinearIsometry.toContinuousLinearMap
    U_B.toLinearIsometry.toContinuousLinearMap x y

end General

section Complete

variable {E F G H : Type*}
  [NormedAddCommGroup E] [InnerProductSpace ℂ E] [CompleteSpace E]
  [NormedAddCommGroup F] [InnerProductSpace ℂ F] [CompleteSpace F]
  [NormedAddCommGroup G] [InnerProductSpace ℂ G] [CompleteSpace G]
  [NormedAddCommGroup H] [InnerProductSpace ℂ H] [CompleteSpace H]

@[simp]
theorem tensorCLM_adjoint (A : E →L[ℂ] G) (B : F →L[ℂ] H) :
    (tensorCLM A B).adjoint = tensorCLM A.adjoint B.adjoint := by
  refine completion_tensor_ext fun x₁ y₁ => ?_
  have hL : innerSL ℂ ((tensorCLM A B).adjoint (tensorPure x₁ y₁)) =
      innerSL ℂ (tensorPure (A.adjoint x₁) (B.adjoint y₁)) := by
    refine completion_tensor_ext fun x₂ y₂ => ?_
    simp only [innerSL_apply_apply, ContinuousLinearMap.adjoint_inner_left, tensorCLM_tensorPure,
      inner_tensorPure]
  have hpt : (tensorCLM A B).adjoint (tensorPure x₁ y₁) =
      tensorPure (A.adjoint x₁) (B.adjoint y₁) := by
    apply ext_inner_right ℂ
    intro z
    exact DFunLike.congr_fun hL z
  simpa [tensorCLM_tensorPure] using hpt

theorem tensorCLM_isSelfAdjoint {A : E →L[ℂ] E} {B : F →L[ℂ] F}
    (hA : IsSelfAdjoint A) (hB : IsSelfAdjoint B) :
    IsSelfAdjoint (tensorCLM A B) := by
  rw [ContinuousLinearMap.isSelfAdjoint_iff', tensorCLM_adjoint,
    ContinuousLinearMap.isSelfAdjoint_iff'.mp hA,
    ContinuousLinearMap.isSelfAdjoint_iff'.mp hB]

theorem tensorCLM_starProjection_isSelfAdjoint (K : ClosedSubmodule ℂ E) :
    IsSelfAdjoint (tensorCLM K.toSubmodule.starProjection (ContinuousLinearMap.id ℂ F)) :=
  tensorCLM_isSelfAdjoint (_root_.isSelfAdjoint_starProjection K.toSubmodule)
    (ContinuousLinearMap.isSelfAdjoint_iff'.mpr ContinuousLinearMap.adjoint_id)

omit [CompleteSpace F] in
theorem tensorCLM_starProjection_isIdempotentElem (K : ClosedSubmodule ℂ E) :
    IsIdempotentElem (tensorCLM K.toSubmodule.starProjection (ContinuousLinearMap.id ℂ F)) :=
  tensorCLM_isIdempotentElem K.toSubmodule.isIdempotentElem_starProjection rfl

theorem tensorCLM_starProjection_isPositive (K : ClosedSubmodule ℂ E) :
    (tensorCLM K.toSubmodule.starProjection (ContinuousLinearMap.id ℂ F)).IsPositive :=
  ContinuousLinearMap.IsPositive.of_isStarProjection
    ⟨tensorCLM_starProjection_isIdempotentElem K, tensorCLM_starProjection_isSelfAdjoint K⟩

theorem tensorCLM_starProjection (K : ClosedSubmodule ℂ E) :
    IsSelfAdjoint (tensorCLM K.toSubmodule.starProjection (ContinuousLinearMap.id ℂ F)) ∧
    IsIdempotentElem (tensorCLM K.toSubmodule.starProjection (ContinuousLinearMap.id ℂ F)) ∧
    (tensorCLM K.toSubmodule.starProjection (ContinuousLinearMap.id ℂ F)).IsPositive :=
  ⟨tensorCLM_starProjection_isSelfAdjoint K,
    tensorCLM_starProjection_isIdempotentElem K,
    tensorCLM_starProjection_isPositive K⟩

theorem tensorCLM_starProjection_right_isSelfAdjoint (K : ClosedSubmodule ℂ F) :
    IsSelfAdjoint (tensorCLM (ContinuousLinearMap.id ℂ E) K.toSubmodule.starProjection) :=
  tensorCLM_isSelfAdjoint (ContinuousLinearMap.isSelfAdjoint_iff'.mpr ContinuousLinearMap.adjoint_id)
    (_root_.isSelfAdjoint_starProjection K.toSubmodule)

omit [CompleteSpace E] in
theorem tensorCLM_starProjection_right_isIdempotentElem (K : ClosedSubmodule ℂ F) :
    IsIdempotentElem (tensorCLM (ContinuousLinearMap.id ℂ E) K.toSubmodule.starProjection) :=
  tensorCLM_isIdempotentElem rfl K.toSubmodule.isIdempotentElem_starProjection

end Complete

end TensorCLM

section TensorSlices

variable {H_A H_B : Type*}
  [NormedAddCommGroup H_A] [InnerProductSpace ℂ H_A]
  [NormedAddCommGroup H_B] [InnerProductSpace ℂ H_B]

/-- Continuous linear slice `y ↦ tensorPure x y` for fixed `x : H_A`. -/
noncomputable def tensorRight (x : H_A) :
    H_B →L[ℂ] Completion (H_A ⊗[ℂ] H_B) :=
  LinearMap.mkContinuous
    { toFun := fun y => tensorPure x y
      map_add' := fun y₁ y₂ => tensorPure_add_right x y₁ y₂
      map_smul' := fun c y => tensorPure_smul_right c x y }
    ‖x‖ (fun y => by simp)

@[simp]
theorem tensorRight_apply (x : H_A) (y : H_B) :
    tensorRight x y = tensorPure x y :=
  rfl

theorem norm_tensorRight_le (x : H_A) :
    ‖(tensorRight x : H_B →L[ℂ] Completion (H_A ⊗[ℂ] H_B))‖ ≤ ‖x‖ :=
  LinearMap.mkContinuous_norm_le _ (norm_nonneg x) _

/-- Continuous linear slice `x ↦ tensorPure x y` for fixed `y : H_B`. -/
noncomputable def tensorLeft (y : H_B) :
    H_A →L[ℂ] Completion (H_A ⊗[ℂ] H_B) :=
  LinearMap.mkContinuous
    { toFun := fun x => tensorPure x y
      map_add' := fun x₁ x₂ => tensorPure_add_left x₁ x₂ y
      map_smul' := fun c x => tensorPure_smul_left c x y }
    ‖y‖ (fun x => by simp [mul_comm])

@[simp]
theorem tensorLeft_apply (y : H_B) (x : H_A) :
    tensorLeft y x = tensorPure x y :=
  rfl

theorem norm_tensorLeft_le (y : H_B) :
    ‖(tensorLeft y : H_A →L[ℂ] Completion (H_A ⊗[ℂ] H_B))‖ ≤ ‖y‖ :=
  LinearMap.mkContinuous_norm_le _ (norm_nonneg y) _

theorem tensorRight_adjoint_tensorPure [CompleteSpace H_A] [CompleteSpace H_B]
    (z a : H_A) (b : H_B) :
    (tensorRight z).adjoint (tensorPure a b) = inner ℂ z a • b := by
  apply ext_inner_left ℂ
  intro v
  rw [ContinuousLinearMap.adjoint_inner_right, tensorRight_apply, inner_tensorPure,
    inner_smul_right, mul_comm]

theorem hilbertBasis_eq_zero_of_inner {ι : Type*} [CompleteSpace H_A]
    (b : HilbertBasis ι ℂ H_A) {z : H_A} (hz : ∀ i : ι, inner ℂ (b i) z = 0) : z = 0 := by
  have h := b.hasSum_repr z
  have hzero : (fun i => b.repr z i • b i) = fun _ => (0 : H_A) := by
    ext i
    rw [b.repr_apply_apply, hz i, zero_smul]
  rw [hzero] at h
  exact (hasSum_zero.unique h).symm

/-- Product Hilbert basis `tensorPure (b_A i) (b_B j)` on `Completion (H_A ⊗[ℂ] H_B)`. -/
noncomputable def hilbertBasisTensor {ι κ : Type*} [CompleteSpace H_A] [CompleteSpace H_B]
    (b_A : HilbertBasis ι ℂ H_A) (b_B : HilbertBasis κ ℂ H_B) :
    HilbertBasis (ι × κ) ℂ (Completion (H_A ⊗[ℂ] H_B)) :=
  HilbertBasis.mkOfOrthogonalEqBot
    (v := fun p : ι × κ => tensorPure (b_A p.1) (b_B p.2))
    (by
      classical
      rw [orthonormal_iff_ite]
      rintro ⟨i₁, j₁⟩ ⟨i₂, j₂⟩
      rw [inner_tensorPure, orthonormal_iff_ite.mp b_A.orthonormal i₁ i₂,
        orthonormal_iff_ite.mp b_B.orthonormal j₁ j₂]
      split_ifs with h1 h2 <;> simp_all [Prod.ext_iff])
    (by
      rw [eq_bot_iff]
      intro z hz
      rw [Submodule.mem_orthogonal'] at hz
      have h1 : ∀ (i : ι) (j : κ), inner ℂ (tensorPure (b_A i) (b_B j)) z = 0 := by
        intro i j
        have h0 := hz (tensorPure (b_A i) (b_B j)) (Submodule.subset_span ⟨(i, j), rfl⟩)
        rw [← inner_conj_symm, h0, map_zero]
      have h2 : ∀ (i : ι) (y : H_B), inner ℂ (tensorPure (b_A i) y) z = 0 := by
        intro i y
        have hslice : (tensorRight (b_A i)).adjoint z = 0 :=
          hilbertBasis_eq_zero_of_inner b_B fun j => by
            rw [ContinuousLinearMap.adjoint_inner_right, tensorRight_apply]
            exact h1 i j
        rw [← tensorRight_apply (b_A i) y, ← ContinuousLinearMap.adjoint_inner_right, hslice,
          inner_zero_right]
      have h3 : ∀ (x : H_A) (y : H_B), inner ℂ (tensorPure x y) z = 0 := by
        intro x y
        have hslice : (tensorLeft y).adjoint z = 0 :=
          hilbertBasis_eq_zero_of_inner b_A fun i => by
            rw [ContinuousLinearMap.adjoint_inner_right, tensorLeft_apply]
            exact h2 i y
        rw [← tensorLeft_apply y x, ← ContinuousLinearMap.adjoint_inner_right, hslice,
          inner_zero_right]
      have hz' : z ∈ (Submodule.span ℂ
          (Set.range fun p : H_A × H_B => tensorPure p.1 p.2))ᗮ := by
        rw [Submodule.mem_orthogonal']
        intro w hw
        refine Submodule.span_induction ?_ ?_ ?_ ?_ hw
        · rintro _ ⟨⟨x, y⟩, rfl⟩
          rw [← inner_conj_symm, h3 x y, map_zero]
        · simp
        · intro a b _ _ ha hb
          simp [inner_add_right, ha, hb]
        · intro c a _ ha
          simp [inner_smul_right, ha]
      have hbot : (Submodule.span ℂ
          (Set.range fun p : H_A × H_B => tensorPure p.1 p.2))ᗮ = ⊥ := by
        rw [← Submodule.orthogonal_closure,
          dense_iff_topologicalClosure_eq_top.mp dense_span_tensorPure, Submodule.top_orthogonal_eq_bot]
      rw [hbot] at hz'
      exact hz')

@[simp]
theorem hilbertBasisTensor_apply {ι κ : Type*} [CompleteSpace H_A] [CompleteSpace H_B]
    (b_A : HilbertBasis ι ℂ H_A) (b_B : HilbertBasis κ ℂ H_B) (p : ι × κ) :
    hilbertBasisTensor b_A b_B p = tensorPure (b_A p.1) (b_B p.2) :=
  congrFun (HilbertBasis.coe_mkOfOrthogonalEqBot _ _) p

end TensorSlices

section PartialTrace

variable {H_A H_B : Type*}
  [NormedAddCommGroup H_A] [InnerProductSpace ℂ H_A] [CompleteSpace H_A]
  [NormedAddCommGroup H_B] [InnerProductSpace ℂ H_B] [CompleteSpace H_B]

omit [CompleteSpace H_A] in
private lemma partialTraceB_double_summable {κ : Type*} (b_B : HilbertBasis κ ℂ H_B)
    (ρ : StateMixture (Completion (H_A ⊗[ℂ] H_B))) (x y : H_A) :
    Summable (fun p : ℕ × κ =>
      (ρ.w p.1 : ℂ) *
        (inner ℂ (ρ.ψ p.1) (tensorPure y (b_B p.2)) * inner ℂ (tensorPure x (b_B p.2)) (ρ.ψ p.1))) := by
  refine Summable.of_norm ?_
  rw [summable_prod_of_nonneg (fun _ => norm_nonneg _)]
  have hrew : ∀ n j,
      (ρ.w n : ℂ) * (inner ℂ (ρ.ψ n) (tensorPure y (b_B j)) * inner ℂ (tensorPure x (b_B j)) (ρ.ψ n)) =
        (ρ.w n : ℂ) *
          (inner ℂ ((tensorRight y).adjoint (ρ.ψ n)) (b_B j) *
            inner ℂ (b_B j) ((tensorRight x).adjoint (ρ.ψ n))) := by
    intro n j
    rw [ContinuousLinearMap.adjoint_inner_left, ContinuousLinearMap.adjoint_inner_right,
      tensorRight_apply, tensorRight_apply]
  have hbound : ∀ n j,
      ‖(ρ.w n : ℂ) *
        (inner ℂ (ρ.ψ n) (tensorPure y (b_B j)) * inner ℂ (tensorPure x (b_B j)) (ρ.ψ n))‖ ≤
        ρ.w n *
          ((‖inner ℂ (b_B j) ((tensorRight y).adjoint (ρ.ψ n))‖ ^ 2 +
            ‖inner ℂ (b_B j) ((tensorRight x).adjoint (ρ.ψ n))‖ ^ 2) / 2) := by
    intro n j
    rw [hrew n j, norm_mul, norm_mul, Complex.norm_real, Real.norm_of_nonneg (ρ.hw n),
      norm_inner_symm ((tensorRight y).adjoint (ρ.ψ n)) (b_B j)]
    refine mul_le_mul_of_nonneg_left ?_ (ρ.hw n)
    nlinarith [sq_nonneg (‖inner ℂ (b_B j) ((tensorRight y).adjoint (ρ.ψ n))‖ -
      ‖inner ℂ (b_B j) ((tensorRight x).adjoint (ρ.ψ n))‖)]
  have hinner_sum : ∀ n, Summable (fun j : κ =>
      ‖(ρ.w n : ℂ) *
        (inner ℂ (ρ.ψ n) (tensorPure y (b_B j)) * inner ℂ (tensorPure x (b_B j)) (ρ.ψ n))‖) := fun n => by
    have hmaj : Summable (fun j : κ =>
        ρ.w n *
          ((‖inner ℂ (b_B j) ((tensorRight y).adjoint (ρ.ψ n))‖ ^ 2 +
            ‖inner ℂ (b_B j) ((tensorRight x).adjoint (ρ.ψ n))‖ ^ 2) / 2)) :=
      (((hilbertBasis_norm_sq_hasSum b_B ((tensorRight y).adjoint (ρ.ψ n))).summable.add
        (hilbertBasis_norm_sq_hasSum b_B ((tensorRight x).adjoint (ρ.ψ n))).summable).div_const
        2).mul_left (ρ.w n)
    exact Summable.of_nonneg_of_le (fun _ => norm_nonneg _) (hbound n) hmaj
  refine ⟨hinner_sum, ?_⟩
  refine Summable.of_nonneg_of_le (fun n => tsum_nonneg fun _ => norm_nonneg _) (fun n => ?_)
    (ρ.hsum.summable.mul_right ((‖y‖ ^ 2 + ‖x‖ ^ 2) / 2))
  have hmaj_has : HasSum (fun j : κ =>
      ρ.w n *
        ((‖inner ℂ (b_B j) ((tensorRight y).adjoint (ρ.ψ n))‖ ^ 2 +
          ‖inner ℂ (b_B j) ((tensorRight x).adjoint (ρ.ψ n))‖ ^ 2) / 2))
      (ρ.w n *
        ((‖(tensorRight y).adjoint (ρ.ψ n)‖ ^ 2 +
          ‖(tensorRight x).adjoint (ρ.ψ n)‖ ^ 2) / 2)) :=
    (((hilbertBasis_norm_sq_hasSum b_B ((tensorRight y).adjoint (ρ.ψ n))).add
      (hilbertBasis_norm_sq_hasSum b_B ((tensorRight x).adjoint (ρ.ψ n)))).div_const
      2).mul_left (ρ.w n)
  have hle1 :
      (∑' j : κ, ‖(ρ.w n : ℂ) *
        (inner ℂ (ρ.ψ n) (tensorPure y (b_B j)) * inner ℂ (tensorPure x (b_B j)) (ρ.ψ n))‖) ≤
      ρ.w n *
        ((‖(tensorRight y).adjoint (ρ.ψ n)‖ ^ 2 +
          ‖(tensorRight x).adjoint (ρ.ψ n)‖ ^ 2) / 2) :=
    ((hinner_sum n).tsum_le_tsum (hbound n) hmaj_has.summable).trans_eq hmaj_has.tsum_eq
  have hny : ‖(tensorRight y).adjoint (ρ.ψ n)‖ ≤ ‖y‖ := by
    calc ‖(tensorRight y).adjoint (ρ.ψ n)‖
        ≤ ‖(tensorRight y).adjoint‖ * ‖ρ.ψ n‖ := (tensorRight y).adjoint.le_opNorm _
      _ = ‖(tensorRight y : H_B →L[ℂ] Completion (H_A ⊗[ℂ] H_B))‖ := by
          rw [LinearIsometryEquiv.norm_map, ρ.hnorm n, mul_one]
      _ ≤ ‖y‖ := norm_tensorRight_le y
  have hnx : ‖(tensorRight x).adjoint (ρ.ψ n)‖ ≤ ‖x‖ := by
    calc ‖(tensorRight x).adjoint (ρ.ψ n)‖
        ≤ ‖(tensorRight x).adjoint‖ * ‖ρ.ψ n‖ := (tensorRight x).adjoint.le_opNorm _
      _ = ‖(tensorRight x : H_B →L[ℂ] Completion (H_A ⊗[ℂ] H_B))‖ := by
          rw [LinearIsometryEquiv.norm_map, ρ.hnorm n, mul_one]
      _ ≤ ‖x‖ := norm_tensorRight_le x
  have hny_sq : ‖(tensorRight y).adjoint (ρ.ψ n)‖ ^ 2 ≤ ‖y‖ ^ 2 :=
    pow_le_pow_left₀ (norm_nonneg _) hny 2
  have hnx_sq : ‖(tensorRight x).adjoint (ρ.ψ n)‖ ^ 2 ≤ ‖x‖ ^ 2 :=
    pow_le_pow_left₀ (norm_nonneg _) hnx 2
  calc (∑' j : κ, ‖(ρ.w n : ℂ) *
        (inner ℂ (ρ.ψ n) (tensorPure y (b_B j)) * inner ℂ (tensorPure x (b_B j)) (ρ.ψ n))‖)
      ≤ ρ.w n * ((‖(tensorRight y).adjoint (ρ.ψ n)‖ ^ 2 +
          ‖(tensorRight x).adjoint (ρ.ψ n)‖ ^ 2) / 2) := hle1
    _ ≤ ρ.w n * ((‖y‖ ^ 2 + ‖x‖ ^ 2) / 2) := by
        exact mul_le_mul_of_nonneg_left (by linarith) (ρ.hw n)

omit [CompleteSpace H_A] in
private lemma partialTraceB_basis_hasSum_tsum {κ : Type*} (b_B : HilbertBasis κ ℂ H_B)
    (ρ : StateMixture (Completion (H_A ⊗[ℂ] H_B))) (x y : H_A) :
    HasSum (fun j : κ => inner ℂ (tensorPure x (b_B j)) (stateOp ρ (tensorPure y (b_B j))))
      (∑' n : ℕ, (ρ.w n : ℂ) *
        inner ℂ ((tensorRight y).adjoint (ρ.ψ n)) ((tensorRight x).adjoint (ρ.ψ n))) := by
  let f : ℕ × κ → ℂ := fun p =>
    (ρ.w p.1 : ℂ) *
      (inner ℂ (ρ.ψ p.1) (tensorPure y (b_B p.2)) * inner ℂ (tensorPure x (b_B p.2)) (ρ.ψ p.1))
  have hf : Summable f := partialTraceB_double_summable b_B ρ x y
  have h_by_n : HasSum (fun n : ℕ => (ρ.w n : ℂ) *
      inner ℂ ((tensorRight y).adjoint (ρ.ψ n)) ((tensorRight x).adjoint (ρ.ψ n))) (∑' p, f p) :=
    hf.hasSum.prod_fiberwise fun n => by
      have h := (b_B.hasSum_inner_mul_inner ((tensorRight y).adjoint (ρ.ψ n))
        ((tensorRight x).adjoint (ρ.ψ n))).mul_left (ρ.w n : ℂ)
      refine h.congr_fun fun j => ?_
      dsimp only [f]
      rw [ContinuousLinearMap.adjoint_inner_left, ContinuousLinearMap.adjoint_inner_right,
        tensorRight_apply, tensorRight_apply]
  have hswap : HasSum (fun p : κ × ℕ => f p.swap) (∑' p, f p) :=
    (Equiv.prodComm κ ℕ).hasSum_iff.mpr hf.hasSum
  have h_by_j : HasSum
      (fun j : κ => inner ℂ (tensorPure x (b_B j)) (stateOp ρ (tensorPure y (b_B j))))
      (∑' p, f p) :=
    hswap.prod_fiberwise fun j =>
      (inner_stateOp_hasSum ρ (tensorPure x (b_B j)) (tensorPure y (b_B j))).congr_fun fun n => rfl
  rwa [h_by_n.tsum_eq]

omit [CompleteSpace H_A] in
private lemma partialTraceB_basis_conj_hasSum {κ : Type*} (b_B : HilbertBasis κ ℂ H_B)
    (ρ : StateMixture (Completion (H_A ⊗[ℂ] H_B))) (x y : H_A) :
    HasSum (fun j : κ => inner ℂ (stateOp ρ (tensorPure y (b_B j))) (tensorPure x (b_B j)))
      (starRingEnd ℂ (∑' n : ℕ, (ρ.w n : ℂ) *
        inner ℂ ((tensorRight y).adjoint (ρ.ψ n)) ((tensorRight x).adjoint (ρ.ψ n)))) := by
  have h := (partialTraceB_basis_hasSum_tsum b_B ρ x y).map (starRingEnd ℂ) Complex.continuous_conj
  refine h.congr_fun fun j => ?_
  simp [inner_conj_symm]

omit [CompleteSpace H_A] in
private lemma partialTraceB_tsum_norm_le (ρ : StateMixture (Completion (H_A ⊗[ℂ] H_B)))
    (x y : H_A) :
    ‖∑' n : ℕ, (ρ.w n : ℂ) *
      inner ℂ ((tensorRight y).adjoint (ρ.ψ n)) ((tensorRight x).adjoint (ρ.ψ n))‖ ≤
      ‖y‖ * ‖x‖ := by
  have hterm : ∀ n,
      ‖(ρ.w n : ℂ) *
        inner ℂ ((tensorRight y).adjoint (ρ.ψ n)) ((tensorRight x).adjoint (ρ.ψ n))‖ ≤
        ρ.w n * (‖y‖ * ‖x‖) := fun n => by
    rw [norm_mul, Complex.norm_real, Real.norm_of_nonneg (ρ.hw n)]
    refine mul_le_mul_of_nonneg_left ?_ (ρ.hw n)
    have hy : ‖(tensorRight y).adjoint (ρ.ψ n)‖ ≤ ‖y‖ := by
      calc ‖(tensorRight y).adjoint (ρ.ψ n)‖
          ≤ ‖(tensorRight y).adjoint‖ * ‖ρ.ψ n‖ := (tensorRight y).adjoint.le_opNorm _
        _ = ‖(tensorRight y : H_B →L[ℂ] Completion (H_A ⊗[ℂ] H_B))‖ := by
            rw [LinearIsometryEquiv.norm_map, ρ.hnorm n, mul_one]
        _ ≤ ‖y‖ := norm_tensorRight_le y
    have hx : ‖(tensorRight x).adjoint (ρ.ψ n)‖ ≤ ‖x‖ := by
      calc ‖(tensorRight x).adjoint (ρ.ψ n)‖
          ≤ ‖(tensorRight x).adjoint‖ * ‖ρ.ψ n‖ := (tensorRight x).adjoint.le_opNorm _
        _ = ‖(tensorRight x : H_B →L[ℂ] Completion (H_A ⊗[ℂ] H_B))‖ := by
            rw [LinearIsometryEquiv.norm_map, ρ.hnorm n, mul_one]
        _ ≤ ‖x‖ := norm_tensorRight_le x
    calc ‖inner ℂ ((tensorRight y).adjoint (ρ.ψ n)) ((tensorRight x).adjoint (ρ.ψ n))‖
        ≤ ‖(tensorRight y).adjoint (ρ.ψ n)‖ * ‖(tensorRight x).adjoint (ρ.ψ n)‖ :=
          norm_inner_le_norm _ _
      _ ≤ ‖y‖ * ‖x‖ := mul_le_mul hy hx (norm_nonneg _) (norm_nonneg _)
  have hsum : Summable (fun n => ‖(ρ.w n : ℂ) *
      inner ℂ ((tensorRight y).adjoint (ρ.ψ n)) ((tensorRight x).adjoint (ρ.ψ n))‖) :=
    Summable.of_nonneg_of_le (fun _ => norm_nonneg _) hterm
      (ρ.hsum.summable.mul_right (‖y‖ * ‖x‖))
  calc ‖∑' n : ℕ, (ρ.w n : ℂ) *
        inner ℂ ((tensorRight y).adjoint (ρ.ψ n)) ((tensorRight x).adjoint (ρ.ψ n))‖
      ≤ ∑' n : ℕ, ‖(ρ.w n : ℂ) *
        inner ℂ ((tensorRight y).adjoint (ρ.ψ n)) ((tensorRight x).adjoint (ρ.ψ n))‖ :=
        norm_tsum_le_tsum_norm hsum
    _ ≤ ∑' n : ℕ, ρ.w n * (‖y‖ * ‖x‖) :=
        hsum.tsum_le_tsum hterm (ρ.hsum.summable.mul_right (‖y‖ * ‖x‖))
    _ = (∑' n : ℕ, ρ.w n) * (‖y‖ * ‖x‖) := tsum_mul_right
    _ = ‖y‖ * ‖x‖ := by rw [ρ.hsum.tsum_eq, one_mul]

private noncomputable def partialTraceB_row {κ : Type*} (b_B : HilbertBasis κ ℂ H_B)
    (ρ : StateMixture (Completion (H_A ⊗[ℂ] H_B))) (y : H_A) : H_A →L[ℂ] ℂ :=
  LinearMap.mkContinuous
    { toFun := fun x =>
        ∑' j : κ, inner ℂ (stateOp ρ (tensorPure y (b_B j))) (tensorPure x (b_B j))
      map_add' := fun x₁ x₂ => by
        have h1 := partialTraceB_basis_conj_hasSum b_B ρ x₁ y
        have h2 := partialTraceB_basis_conj_hasSum b_B ρ x₂ y
        have h12 := partialTraceB_basis_conj_hasSum b_B ρ (x₁ + x₂) y
        rw [h12.tsum_eq, h1.tsum_eq, h2.tsum_eq]
        refine h12.unique ((h1.add h2).congr_fun fun j => ?_)
        simp [tensorPure_add_left, inner_add_right]
      map_smul' := fun c x => by
        have h1 := partialTraceB_basis_conj_hasSum b_B ρ x y
        have hc := partialTraceB_basis_conj_hasSum b_B ρ (c • x) y
        dsimp only [RingHom.id_apply]
        rw [hc.tsum_eq, h1.tsum_eq]
        refine hc.unique ((h1.const_smul c).congr_fun fun j => ?_)
        simp [tensorPure_smul_left, inner_smul_right] }
    ‖y‖ (fun x => by
      change ‖∑' j : κ, inner ℂ (stateOp ρ (tensorPure y (b_B j))) (tensorPure x (b_B j))‖ ≤
        ‖y‖ * ‖x‖
      have h := (partialTraceB_basis_conj_hasSum b_B ρ x y).tsum_eq
      rw [h, Complex.norm_conj]
      exact partialTraceB_tsum_norm_le ρ x y)

omit [CompleteSpace H_A] in
private lemma partialTraceB_row_apply {κ : Type*} (b_B : HilbertBasis κ ℂ H_B)
    (ρ : StateMixture (Completion (H_A ⊗[ℂ] H_B))) (y x : H_A) :
    partialTraceB_row b_B ρ y x =
      ∑' j : κ, inner ℂ (stateOp ρ (tensorPure y (b_B j))) (tensorPure x (b_B j)) :=
  rfl

omit [CompleteSpace H_A] in
private lemma partialTraceB_row_add {κ : Type*} (b_B : HilbertBasis κ ℂ H_B)
    (ρ : StateMixture (Completion (H_A ⊗[ℂ] H_B))) (y₁ y₂ : H_A) :
    partialTraceB_row b_B ρ (y₁ + y₂) =
      partialTraceB_row b_B ρ y₁ + partialTraceB_row b_B ρ y₂ := by
  ext x
  change partialTraceB_row b_B ρ (y₁ + y₂) x =
    partialTraceB_row b_B ρ y₁ x + partialTraceB_row b_B ρ y₂ x
  simp only [partialTraceB_row_apply]
  have h1 := partialTraceB_basis_conj_hasSum b_B ρ x y₁
  have h2 := partialTraceB_basis_conj_hasSum b_B ρ x y₂
  have h12 := partialTraceB_basis_conj_hasSum b_B ρ x (y₁ + y₂)
  rw [h12.tsum_eq, h1.tsum_eq, h2.tsum_eq]
  refine h12.unique ((h1.add h2).congr_fun fun j => ?_)
  simp [tensorPure_add_left, map_add, inner_add_left]

omit [CompleteSpace H_A] in
private lemma partialTraceB_row_smul {κ : Type*} (b_B : HilbertBasis κ ℂ H_B)
    (ρ : StateMixture (Completion (H_A ⊗[ℂ] H_B))) (c : ℂ) (y : H_A) :
    partialTraceB_row b_B ρ (c • y) =
      starRingEnd ℂ c • partialTraceB_row b_B ρ y := by
  ext x
  change partialTraceB_row b_B ρ (c • y) x =
    starRingEnd ℂ c * partialTraceB_row b_B ρ y x
  simp only [partialTraceB_row_apply]
  have h1 := partialTraceB_basis_conj_hasSum b_B ρ x y
  have hc := partialTraceB_basis_conj_hasSum b_B ρ x (c • y)
  rw [hc.tsum_eq, h1.tsum_eq]
  refine hc.unique ((h1.const_smul (starRingEnd ℂ c)).congr_fun fun j => ?_)
  simp [tensorPure_smul_left, map_smul, inner_smul_left]

private noncomputable def partialTraceB_sesq {κ : Type*} (b_B : HilbertBasis κ ℂ H_B)
    (ρ : StateMixture (Completion (H_A ⊗[ℂ] H_B))) :
    H_A →L⋆[ℂ] H_A →L[ℂ] ℂ :=
  LinearMap.mkContinuous
    { toFun := fun y => partialTraceB_row b_B ρ y
      map_add' := fun y₁ y₂ => partialTraceB_row_add b_B ρ y₁ y₂
      map_smul' := fun c y => partialTraceB_row_smul b_B ρ c y }
    1 (fun y => by
      change ‖partialTraceB_row b_B ρ y‖ ≤ 1 * ‖y‖
      rw [one_mul]
      exact LinearMap.mkContinuous_norm_le _ (norm_nonneg y) _)

/-- Partial trace of a composite `StateMixture` over subsystem `H_B` with respect to a Hilbert
basis `b_B` of `H_B`. -/
noncomputable def partialTraceB {κ : Type*} (b_B : HilbertBasis κ ℂ H_B)
    (ρ : StateMixture (Completion (H_A ⊗[ℂ] H_B))) : H_A →L[ℂ] H_A :=
  InnerProductSpace.continuousLinearMapOfBilin (partialTraceB_sesq b_B ρ)

theorem inner_partialTraceB_hasSum {κ : Type*} (b_B : HilbertBasis κ ℂ H_B)
    (ρ : StateMixture (Completion (H_A ⊗[ℂ] H_B))) (x y : H_A) :
    HasSum (fun j : κ => inner ℂ (tensorPure x (b_B j)) (stateOp ρ (tensorPure y (b_B j))))
      (inner ℂ x (partialTraceB b_B ρ y)) := by
  have heq : inner ℂ x (partialTraceB b_B ρ y) =
      starRingEnd ℂ (partialTraceB_sesq b_B ρ y x) := by
    rw [← inner_conj_symm x (partialTraceB b_B ρ y), partialTraceB,
      InnerProductSpace.continuousLinearMapOfBilin_apply]
  have hts : partialTraceB_sesq b_B ρ y x =
      starRingEnd ℂ (∑' n : ℕ, (ρ.w n : ℂ) *
        inner ℂ ((tensorRight y).adjoint (ρ.ψ n)) ((tensorRight x).adjoint (ρ.ψ n))) :=
    (partialTraceB_basis_conj_hasSum b_B ρ x y).tsum_eq
  rw [heq, hts]
  simp only [starRingEnd_self_apply]
  exact partialTraceB_basis_hasSum_tsum b_B ρ x y

theorem inner_partialTraceB_eq_tsum {κ : Type*} (b_B : HilbertBasis κ ℂ H_B)
    (ρ : StateMixture (Completion (H_A ⊗[ℂ] H_B))) (x y : H_A) :
    inner ℂ x (partialTraceB b_B ρ y) =
      ∑' n : ℕ, (ρ.w n : ℂ) *
        inner ℂ ((tensorRight y).adjoint (ρ.ψ n)) ((tensorRight x).adjoint (ρ.ψ n)) :=
  (inner_partialTraceB_hasSum b_B ρ x y).unique (partialTraceB_basis_hasSum_tsum b_B ρ x y)

theorem partialTraceB_independent_of_basis {κ₁ κ₂ : Type*}
    (b₁ : HilbertBasis κ₁ ℂ H_B) (b₂ : HilbertBasis κ₂ ℂ H_B)
    (ρ : StateMixture (Completion (H_A ⊗[ℂ] H_B))) :
    partialTraceB b₁ ρ = partialTraceB b₂ ρ := by
  ext y
  apply ext_inner_left ℂ
  intro x
  rw [inner_partialTraceB_eq_tsum b₁ ρ x y, inner_partialTraceB_eq_tsum b₂ ρ x y]

theorem partialTraceB_inner_symm {κ : Type*} (b_B : HilbertBasis κ ℂ H_B)
    (ρ : StateMixture (Completion (H_A ⊗[ℂ] H_B))) (x y : H_A) :
    inner ℂ x (partialTraceB b_B ρ y) = inner ℂ (partialTraceB b_B ρ x) y := by
  have hsum : HasSum (fun n : ℕ => (ρ.w n : ℂ) *
      inner ℂ ((tensorRight x).adjoint (ρ.ψ n)) ((tensorRight y).adjoint (ρ.ψ n)))
      (inner ℂ y (partialTraceB b_B ρ x)) := by
    rw [inner_partialTraceB_eq_tsum]
    have hnorm : ∀ n, ‖(ρ.w n : ℂ) *
        inner ℂ ((tensorRight x).adjoint (ρ.ψ n)) ((tensorRight y).adjoint (ρ.ψ n))‖ ≤
        ρ.w n * (‖x‖ * ‖y‖) := by
      intro n
      rw [norm_mul, Complex.norm_real, Real.norm_of_nonneg (ρ.hw n)]
      refine mul_le_mul_of_nonneg_left ?_ (ρ.hw n)
      calc ‖inner ℂ ((tensorRight x).adjoint (ρ.ψ n)) ((tensorRight y).adjoint (ρ.ψ n))‖
          ≤ ‖(tensorRight x).adjoint (ρ.ψ n)‖ * ‖(tensorRight y).adjoint (ρ.ψ n)‖ :=
            norm_inner_le_norm _ _
        _ ≤ ‖x‖ * ‖y‖ := by
            refine mul_le_mul ?_ ?_ (norm_nonneg _) (norm_nonneg _)
            · calc ‖(tensorRight x).adjoint (ρ.ψ n)‖
                  ≤ ‖(tensorRight x).adjoint‖ * ‖ρ.ψ n‖ := (tensorRight x).adjoint.le_opNorm _
                _ ≤ ‖x‖ := by
                    rw [LinearIsometryEquiv.norm_map, ρ.hnorm n, mul_one]
                    exact norm_tensorRight_le x
            · calc ‖(tensorRight y).adjoint (ρ.ψ n)‖
                  ≤ ‖(tensorRight y).adjoint‖ * ‖ρ.ψ n‖ := (tensorRight y).adjoint.le_opNorm _
                _ ≤ ‖y‖ := by
                    rw [LinearIsometryEquiv.norm_map, ρ.hnorm n, mul_one]
                    exact norm_tensorRight_le y
    exact (Summable.of_norm (Summable.of_nonneg_of_le (fun _ => norm_nonneg _) hnorm
      (ρ.hsum.summable.mul_right (‖x‖ * ‖y‖)))).hasSum
  have hconj := (hsum.map (starRingEnd ℂ) Complex.continuous_conj).tsum_eq
  rw [inner_conj_symm] at hconj
  rw [inner_partialTraceB_eq_tsum, ← hconj]
  congr 1; ext n
  simp [map_mul, Complex.conj_ofReal, inner_conj_symm]

theorem partialTraceB_selfAdjoint {κ : Type*} (b_B : HilbertBasis κ ℂ H_B)
    (ρ : StateMixture (Completion (H_A ⊗[ℂ] H_B))) :
    IsSelfAdjoint (partialTraceB b_B ρ) := by
  rw [ContinuousLinearMap.isSelfAdjoint_iff']
  ext y
  apply ext_inner_left ℂ
  intro x
  rw [ContinuousLinearMap.adjoint_inner_right, ← partialTraceB_inner_symm]

theorem partialTraceB_isPositive {κ : Type*} (b_B : HilbertBasis κ ℂ H_B)
    (ρ : StateMixture (Completion (H_A ⊗[ℂ] H_B))) :
    (partialTraceB b_B ρ).IsPositive := by
  rw [ContinuousLinearMap.isPositive_iff_complex]
  intro x
  rw [← partialTraceB_inner_symm, inner_partialTraceB_eq_tsum]
  have hreal : (∑' n : ℕ, (ρ.w n : ℂ) *
      inner ℂ ((tensorRight x).adjoint (ρ.ψ n)) ((tensorRight x).adjoint (ρ.ψ n))) =
      ((∑' n : ℕ, ρ.w n * ‖(tensorRight x).adjoint (ρ.ψ n)‖ ^ 2 : ℝ) : ℂ) := by
    rw [Complex.ofReal_tsum]
    congr 1; ext n
    rw [inner_self_eq_norm_sq_to_K, RCLike.ofReal_eq_complex_ofReal]
    push_cast; rfl
  rw [hreal]
  simp only [RCLike.re_to_complex, Complex.ofReal_re]
  exact ⟨trivial, tsum_nonneg fun n => mul_nonneg (ρ.hw n) (sq_nonneg _)⟩

theorem partialTraceB_expectation_hasSum {ι κ : Type*}
    (b_A : HilbertBasis ι ℂ H_A) (b_B : HilbertBasis κ ℂ H_B)
    (ρ : StateMixture (Completion (H_A ⊗[ℂ] H_B))) (A : H_A →L[ℂ] H_A) :
    HasSum (fun i : ι => inner ℂ (b_A i) (partialTraceB b_B ρ (A (b_A i))))
      (∑' n : ℕ, (ρ.w n : ℂ) *
        inner ℂ (ρ.ψ n) (tensorCLM A (ContinuousLinearMap.id ℂ H_B) (ρ.ψ n))) := by
  let b_AB := hilbertBasisTensor b_A b_B
  have hAB := stateOp_bounded_trace_hasSum b_AB ρ (tensorCLM A (ContinuousLinearMap.id ℂ H_B))
  have hAB' : HasSum (fun p : ι × κ =>
      inner ℂ (tensorPure (b_A p.1) (b_B p.2))
        (stateOp ρ (tensorPure (A (b_A p.1)) (b_B p.2))))
      (∑' n : ℕ, (ρ.w n : ℂ) *
        inner ℂ (ρ.ψ n) (tensorCLM A (ContinuousLinearMap.id ℂ H_B) (ρ.ψ n))) := by
    refine hAB.congr_fun fun p => ?_
    simp [b_AB, tensorCLM_tensorPure]
  exact hAB'.prod_fiberwise fun i => inner_partialTraceB_hasSum b_B ρ (b_A i) (A (b_A i))

theorem partialTraceB_expectation {ι κ : Type*}
    (b_A : HilbertBasis ι ℂ H_A) (b_B : HilbertBasis κ ℂ H_B)
    (ρ : StateMixture (Completion (H_A ⊗[ℂ] H_B))) (A : H_A →L[ℂ] H_A) :
    ∑' i : ι, inner ℂ (b_A i) (partialTraceB b_B ρ (A (b_A i))) =
      ∑' n : ℕ, (ρ.w n : ℂ) *
        inner ℂ (ρ.ψ n) (tensorCLM A (ContinuousLinearMap.id ℂ H_B) (ρ.ψ n)) :=
  (partialTraceB_expectation_hasSum b_A b_B ρ A).tsum_eq

theorem partialTraceB_trace_eq_one {ι κ : Type*}
    (b_A : HilbertBasis ι ℂ H_A) (b_B : HilbertBasis κ ℂ H_B)
    (ρ : StateMixture (Completion (H_A ⊗[ℂ] H_B))) :
    ∑' i : ι, inner ℂ (b_A i) (partialTraceB b_B ρ (b_A i)) = 1 := by
  have h := partialTraceB_expectation b_A b_B ρ (ContinuousLinearMap.id ℂ H_A)
  simp only [ContinuousLinearMap.id_apply, tensorCLM_id] at h
  rw [h]
  have hnorm : (fun n => (ρ.w n : ℂ) * inner ℂ (ρ.ψ n) (ρ.ψ n)) = fun n => (ρ.w n : ℂ) := by
    ext n
    rw [inner_self_eq_norm_sq_to_K, ρ.hnorm n]
    simp
  rw [hnorm, ← Complex.ofReal_tsum, ρ.hsum.tsum_eq, Complex.ofReal_one]

end PartialTrace

section MarginalUniqueness

variable {H_A H_B : Type*}
  [NormedAddCommGroup H_A] [InnerProductSpace ℂ H_A] [CompleteSpace H_A]
  [NormedAddCommGroup H_B] [InnerProductSpace ℂ H_B] [CompleteSpace H_B]

private lemma starProjection_ray_unit_apply {u : H_A} (hu : ‖u‖ = 1) (v : H_A) :
    (ray u).toSubmodule.starProjection v = inner ℂ u v • u := by
  simp [ray, Submodule.starProjection_singleton, hu]

omit [CompleteSpace H_A] [CompleteSpace H_B] in
private lemma ray_expectation_summable
    (ρ : StateMixture (Completion (H_A ⊗[ℂ] H_B))) (P : H_A →L[ℂ] H_A) (hP : ‖P‖ ≤ 1) :
    Summable (fun n : ℕ =>
      (ρ.w n : ℂ) * inner ℂ (ρ.ψ n) (tensorCLM P (ContinuousLinearMap.id ℂ H_B) (ρ.ψ n))) := by
  refine Summable.of_norm ?_
  refine Summable.of_nonneg_of_le (fun _ => norm_nonneg _) (fun n => ?_) ρ.hsum.summable
  rw [norm_mul, Complex.norm_real, Real.norm_of_nonneg (ρ.hw n)]
  refine mul_le_of_le_one_right (ρ.hw n) ?_
  have hn : ‖tensorCLM P (ContinuousLinearMap.id ℂ H_B) (ρ.ψ n)‖ ≤ 1 := by
    calc ‖tensorCLM P (ContinuousLinearMap.id ℂ H_B) (ρ.ψ n)‖
        ≤ (‖P‖ * ‖ContinuousLinearMap.id ℂ H_B‖) * ‖ρ.ψ n‖ :=
          norm_tensorCLM_apply_le _ _ _
      _ ≤ (1 * 1) * 1 := by
          gcongr
          · exact ContinuousLinearMap.norm_id_le
          · exact (ρ.hnorm n).le
      _ = 1 := by norm_num
  calc ‖inner ℂ (ρ.ψ n) (tensorCLM P (ContinuousLinearMap.id ℂ H_B) (ρ.ψ n))‖
      ≤ ‖ρ.ψ n‖ * ‖tensorCLM P (ContinuousLinearMap.id ℂ H_B) (ρ.ψ n)‖ :=
        norm_inner_le_norm _ _
    _ ≤ 1 * 1 := by
        gcongr
        exact (ρ.hnorm n).le
    _ = 1 := mul_one 1

theorem partialTraceB_ray_expectation {κ : Type*} (b_B : HilbertBasis κ ℂ H_B)
    (ρ : StateMixture (Completion (H_A ⊗[ℂ] H_B))) (x : H_A) :
    inner ℂ x (partialTraceB b_B ρ x) =
      ∑' n : ℕ, (ρ.w n : ℂ) *
        inner ℂ (ρ.ψ n) (tensorCLM (ray x).toSubmodule.starProjection
          (ContinuousLinearMap.id ℂ H_B) (ρ.ψ n)) * (‖x‖ ^ 2 : ℂ) := by
  by_cases hx : x = 0
  · subst hx; simp
  · obtain ⟨w, b_A, _⟩ := exists_hilbertBasis ℂ H_A
    let u : H_A := (‖x‖⁻¹ : ℂ) • x
    have hu : ‖u‖ = 1 := norm_smul_inv_norm hx
    have hnx : (‖x‖ : ℂ) ≠ 0 := by exact_mod_cast norm_ne_zero_iff.mpr hx
    have hxu : x = (‖x‖ : ℂ) • u := by
      simp [u, smul_smul, mul_inv_cancel₀ hnx]
    have hray : ray x = ray u := ClosedSubmodule.toSubmodule_injective <| by
      dsimp only [ray]; rw [hxu]
      exact Submodule.span_singleton_smul_eq hnx.isUnit u
    have hexp := partialTraceB_expectation b_A b_B ρ (ray u).toSubmodule.starProjection
    have hlhs : ∑' i : w, inner ℂ (b_A i)
        (partialTraceB b_B ρ ((ray u).toSubmodule.starProjection (b_A i))) =
        inner ℂ u (partialTraceB b_B ρ u) := by
      have hhas := b_A.hasSum_inner_mul_inner u (partialTraceB b_B ρ u)
      refine (hhas.congr_fun fun i => ?_).tsum_eq
      rw [starProjection_ray_unit_apply hu (b_A i), map_smul, inner_smul_right]
    rw [hlhs] at hexp
    have hnormP : ‖(ray x).toSubmodule.starProjection‖ ≤ 1 :=
      ContinuousLinearMap.opNorm_le_bound _ zero_le_one fun v => by
        simpa using (ray x).toSubmodule.norm_starProjection_apply_le v
    have hsum := (ray_expectation_summable ρ (ray x).toSubmodule.starProjection hnormP).tsum_mul_right
      ((‖x‖ : ℂ) ^ 2)
    rw [hsum, hray, ← hexp]
    conv_lhs => rw [hxu]
    rw [map_smul, inner_smul_left, inner_smul_right, Complex.conj_ofReal]
    ring

theorem partialTraceB_marginal_eq {ι κ : Type*}
    (b_A : HilbertBasis ι ℂ H_A) (b_B : HilbertBasis κ ℂ H_B)
    (ρ : StateMixture (Completion (H_A ⊗[ℂ] H_B))) (K : ClosedSubmodule ℂ H_A) :
    ∑' i : ι, inner ℂ (b_A i) (partialTraceB b_B ρ (K.toSubmodule.starProjection (b_A i))) =
      ∑' n : ℕ, (ρ.w n : ℂ) *
        inner ℂ (ρ.ψ n) (tensorCLM K.toSubmodule.starProjection (ContinuousLinearMap.id ℂ H_B) (ρ.ψ n)) :=
  partialTraceB_expectation b_A b_B ρ K.toSubmodule.starProjection

/-- Uniqueness of the partial trace from diagonal ray marginal weights via polarization
(`ext_inner_map`). -/
theorem partialTraceB_unique_of_ray_marginals {κ : Type*} (b_B : HilbertBasis κ ℂ H_B)
    (ρ : StateMixture (Completion (H_A ⊗[ℂ] H_B))) (σ : H_A →L[ℂ] H_A)
    (hσ : ∀ x : H_A, inner ℂ x (σ x) =
      ∑' n : ℕ, (ρ.w n : ℂ) *
        inner ℂ (ρ.ψ n) (tensorCLM (ray x).toSubmodule.starProjection
          (ContinuousLinearMap.id ℂ H_B) (ρ.ψ n)) * (‖x‖ ^ 2 : ℂ)) :
    σ = partialTraceB b_B ρ := by
  have hinner : ∀ x : H_A, inner ℂ (σ.toLinearMap x) x =
      inner ℂ ((partialTraceB b_B ρ).toLinearMap x) x := by
    intro x
    rw [ContinuousLinearMap.coe_coe, ContinuousLinearMap.coe_coe,
      ← inner_conj_symm (σ x) x, ← inner_conj_symm (partialTraceB b_B ρ x) x,
      hσ x, partialTraceB_ray_expectation b_B ρ x]
  have hlin : σ.toLinearMap = (partialTraceB b_B ρ).toLinearMap :=
    (_root_.ext_inner_map σ.toLinearMap (partialTraceB b_B ρ).toLinearMap).mp hinner
  exact ContinuousLinearMap.coe_inj.mp hlin

/-- Uniqueness of the partial trace from the Paper 1 §3.6 Sum Rule (basis-trace marginal
consistency across all closed event submodules `K : ClosedSubmodule ℂ H_A`). -/
theorem partialTraceB_unique_of_marginals {ι κ : Type*}
    (b_A : HilbertBasis ι ℂ H_A) (b_B : HilbertBasis κ ℂ H_B)
    (ρ : StateMixture (Completion (H_A ⊗[ℂ] H_B))) (σ : H_A →L[ℂ] H_A)
    (hσ : ∀ K : ClosedSubmodule ℂ H_A,
      ∑' i : ι, inner ℂ (b_A i) (σ (K.toSubmodule.starProjection (b_A i))) =
        ∑' n : ℕ, (ρ.w n : ℂ) *
          inner ℂ (ρ.ψ n) (tensorCLM K.toSubmodule.starProjection
            (ContinuousLinearMap.id ℂ H_B) (ρ.ψ n))) :
    σ = partialTraceB b_B ρ := by
  refine partialTraceB_unique_of_ray_marginals b_B ρ σ fun x => ?_
  by_cases hx : x = 0
  · subst hx; simp
  · let u : H_A := (‖x‖⁻¹ : ℂ) • x
    have hu : ‖u‖ = 1 := norm_smul_inv_norm hx
    have hnx : (‖x‖ : ℂ) ≠ 0 := by exact_mod_cast norm_ne_zero_iff.mpr hx
    have hxu : x = (‖x‖ : ℂ) • u := by
      simp [u, smul_smul, mul_inv_cancel₀ hnx]
    have hray : ray x = ray u := ClosedSubmodule.toSubmodule_injective <| by
      dsimp only [ray]; rw [hxu]
      exact Submodule.span_singleton_smul_eq hnx.isUnit u
    have hlhs : ∑' i : ι, inner ℂ (b_A i) (σ ((ray u).toSubmodule.starProjection (b_A i))) =
        inner ℂ u (σ u) := by
      have hhas := b_A.hasSum_inner_mul_inner u (σ u)
      refine (hhas.congr_fun fun i => ?_).tsum_eq
      rw [starProjection_ray_unit_apply hu (b_A i), map_smul, inner_smul_right]
    have hσu : inner ℂ u (σ u) = ∑' n : ℕ, (ρ.w n : ℂ) *
        inner ℂ (ρ.ψ n) (tensorCLM (ray u).toSubmodule.starProjection
          (ContinuousLinearMap.id ℂ H_B) (ρ.ψ n)) := by
      rw [← hlhs, hσ (ray u)]
    have hnormP : ‖(ray x).toSubmodule.starProjection‖ ≤ 1 :=
      ContinuousLinearMap.opNorm_le_bound _ zero_le_one fun v => by
        simpa using (ray x).toSubmodule.norm_starProjection_apply_le v
    have hsum := (ray_expectation_summable ρ (ray x).toSubmodule.starProjection hnormP).tsum_mul_right
      ((‖x‖ : ℂ) ^ 2)
    rw [hsum, hray, ← hσu]
    conv_lhs => rw [hxu]
    rw [map_smul, inner_smul_left, inner_smul_right, Complex.conj_ofReal]
    ring

end MarginalUniqueness

section Purification

variable {H_A H_B : Type*}
  [NormedAddCommGroup H_A] [InnerProductSpace ℂ H_A] [CompleteSpace H_A]
  [NormedAddCommGroup H_B] [InnerProductSpace ℂ H_B] [CompleteSpace H_B]

omit [CompleteSpace H_B] in
private lemma purifyVec_orthonormal (ρ : StateMixture H_A) {e : ℕ → H_B} (he : Orthonormal ℂ e) :
    Orthonormal ℂ (fun n : ℕ => tensorPure (ρ.ψ n) (e n)) := by
  rw [orthonormal_iff_ite]
  intro m n
  rw [inner_tensorPure, orthonormal_iff_ite.mp he m n]
  split_ifs with h
  · subst h
    rw [inner_self_eq_norm_sq_to_K, ρ.hnorm m]
    simp
  · simp

omit [CompleteSpace H_B] in
private lemma purifyVec_summable (ρ : StateMixture H_A) (e : ℕ → H_B) (he : Orthonormal ℂ e) :
    Summable (fun n : ℕ => ((Real.sqrt (ρ.w n) : ℝ) : ℂ) • tensorPure (ρ.ψ n) (e n)) := by
  have horth := (purifyVec_orthonormal ρ he).orthogonalFamily
  have hsq : Summable (fun n : ℕ => ‖((Real.sqrt (ρ.w n) : ℝ) : ℂ)‖ ^ 2) := by
    have heq : (fun n : ℕ => ‖((Real.sqrt (ρ.w n) : ℝ) : ℂ)‖ ^ 2) = ρ.w := by
      ext n
      rw [Complex.norm_real, Real.norm_of_nonneg (Real.sqrt_nonneg _), Real.sq_sqrt (ρ.hw n)]
    rw [heq]
    exact ρ.hsum.summable
  have hs := (horth.summable_iff_norm_sq_summable fun n => ((Real.sqrt (ρ.w n) : ℝ) : ℂ)).mpr hsq
  simpa [LinearIsometry.toSpanSingleton_apply] using hs

/-- Canonical purification of a mixed state `ρ : StateMixture H_A` along an orthonormal sequence
`e : ℕ → H_B`: `|Ψ⟩ = ∑' n, √(w_n) (ψ_n ⊗ e_n)`. -/
noncomputable def purifyVec (ρ : StateMixture H_A) (e : ℕ → H_B) (he : Orthonormal ℂ e) :
    Completion (H_A ⊗[ℂ] H_B) :=
  let _ := he
  ∑' n : ℕ, ((Real.sqrt (ρ.w n) : ℝ) : ℂ) • tensorPure (ρ.ψ n) (e n)

omit [CompleteSpace H_B] in
theorem purifyVec_hasSum (ρ : StateMixture H_A) (e : ℕ → H_B) (he : Orthonormal ℂ e) :
    HasSum (fun n : ℕ => ((Real.sqrt (ρ.w n) : ℝ) : ℂ) • tensorPure (ρ.ψ n) (e n))
      (purifyVec ρ e he) :=
  (purifyVec_summable ρ e he).hasSum

omit [CompleteSpace H_B] in
theorem purifyVec_norm (ρ : StateMixture H_A) (e : ℕ → H_B) (he : Orthonormal ℂ e) :
    ‖purifyVec ρ e he‖ = 1 := by
  have horth := (purifyVec_orthonormal ρ he).orthogonalFamily
  have hhas := purifyVec_hasSum ρ e he
  have htend1 : Filter.Tendsto
      (fun s : Finset ℕ => ‖∑ n ∈ s, ((Real.sqrt (ρ.w n) : ℝ) : ℂ) • tensorPure (ρ.ψ n) (e n)‖ ^ 2)
      Filter.atTop (𝓝 (‖purifyVec ρ e he‖ ^ 2)) :=
    (hhas.norm.pow 2)
  have hsum_eq : (fun s : Finset ℕ =>
      ‖∑ n ∈ s, ((Real.sqrt (ρ.w n) : ℝ) : ℂ) • tensorPure (ρ.ψ n) (e n)‖ ^ 2) =
      fun s : Finset ℕ => ∑ n ∈ s, ρ.w n := by
    ext s
    have hnorm := horth.norm_sum (fun n => ((Real.sqrt (ρ.w n) : ℝ) : ℂ)) s
    simp only [LinearIsometry.toSpanSingleton_apply] at hnorm
    rw [hnorm]
    refine Finset.sum_congr rfl fun n _ => ?_
    rw [Complex.norm_real, Real.norm_of_nonneg (Real.sqrt_nonneg _), Real.sq_sqrt (ρ.hw n)]
  rw [hsum_eq] at htend1
  have hsq : ‖purifyVec ρ e he‖ ^ 2 = 1 := tendsto_nhds_unique htend1 ρ.hsum
  have hsq' : ‖purifyVec ρ e he‖ ^ 2 = (1 : ℝ) ^ 2 := by simpa using hsq
  exact (sq_eq_sq₀ (norm_nonneg _) zero_le_one).mp hsq'

theorem partialTraceB_purifyVec {κ : Type*} (b_B : HilbertBasis κ ℂ H_B)
    (ρ : StateMixture H_A) (e : ℕ → H_B) (he : Orthonormal ℂ e) :
    partialTraceB b_B (StateMixture.pure (purifyVec ρ e he) (purifyVec_norm ρ e he)) =
      stateOp ρ := by
  ext y
  apply ext_inner_left ℂ
  intro x
  let Ψ := purifyVec ρ e he
  have hL : inner ℂ x (partialTraceB b_B (StateMixture.pure Ψ (purifyVec_norm ρ e he)) y) =
      inner ℂ ((tensorRight y).adjoint Ψ) ((tensorRight x).adjoint Ψ) := by
    rw [inner_partialTraceB_eq_tsum b_B (StateMixture.pure Ψ (purifyVec_norm ρ e he)) x y]
    have h0 : (fun n : ℕ => ((StateMixture.pure Ψ (purifyVec_norm ρ e he)).w n : ℂ) *
        inner ℂ ((tensorRight y).adjoint ((StateMixture.pure Ψ (purifyVec_norm ρ e he)).ψ n))
          ((tensorRight x).adjoint ((StateMixture.pure Ψ (purifyVec_norm ρ e he)).ψ n))) =
        fun n : ℕ => if n = 0 then
          inner ℂ ((tensorRight y).adjoint Ψ) ((tensorRight x).adjoint Ψ) else 0 := by
      ext n; dsimp [StateMixture.pure]; split_ifs <;> simp
    rw [h0, tsum_ite_eq]
  have hslice : ∀ z : H_A,
      HasSum (fun n : ℕ => (((Real.sqrt (ρ.w n) : ℝ) : ℂ) * inner ℂ z (ρ.ψ n)) • e n)
        ((tensorRight z).adjoint Ψ) := by
    intro z
    have hm := (purifyVec_hasSum ρ e he).mapL (tensorRight z).adjoint
    refine hm.congr_fun fun n => ?_
    rw [map_smul, tensorRight_adjoint_tensorPure, smul_smul]
  have hx_sum := hslice x
  have hy_sum := hslice y
  have heval : ∀ m : ℕ,
      inner ℂ ((tensorRight y).adjoint Ψ) (e m) =
        ((Real.sqrt (ρ.w m) : ℝ) : ℂ) * inner ℂ (ρ.ψ m) y := by
    intro m
    have hm' := (hy_sum.mapL (innerSL ℂ (e m))).map (starRingEnd ℂ) Complex.continuous_conj
    have hm'' : HasSum
        (fun n : ℕ => if n = m then ((Real.sqrt (ρ.w m) : ℝ) : ℂ) * inner ℂ (ρ.ψ m) y else 0)
        (inner ℂ ((tensorRight y).adjoint Ψ) (e m)) := by
      rw [← inner_conj_symm ((tensorRight y).adjoint Ψ) (e m)]
      refine hm'.congr_fun fun n => ?_
      dsimp only [Function.comp_def]
      rw [innerSL_apply_apply, inner_smul_right, map_mul, map_mul, Complex.conj_ofReal,
        inner_conj_symm, inner_conj_symm, orthonormal_iff_ite.mp he n m]
      by_cases h : n = m
      · subst h; simp
      · simp [h]
    exact hm''.unique (hasSum_ite_eq m _)
  have hinner_sum : HasSum
      (fun m : ℕ => (ρ.w m : ℂ) * (inner ℂ (ρ.ψ m) y * inner ℂ x (ρ.ψ m)))
      (inner ℂ ((tensorRight y).adjoint Ψ) ((tensorRight x).adjoint Ψ)) := by
    have hm := hx_sum.mapL (innerSL ℂ ((tensorRight y).adjoint Ψ))
    refine hm.congr_fun fun m => ?_
    rw [innerSL_apply_apply, inner_smul_right, heval m]
    have hsq : ((Real.sqrt (ρ.w m) : ℝ) : ℂ) * ((Real.sqrt (ρ.w m) : ℝ) : ℂ) = (ρ.w m : ℂ) := by
      rw [← Complex.ofReal_mul, Real.mul_self_sqrt (ρ.hw m)]
    calc (ρ.w m : ℂ) * (inner ℂ (ρ.ψ m) y * inner ℂ x (ρ.ψ m))
        = (((Real.sqrt (ρ.w m) : ℝ) : ℂ) * ((Real.sqrt (ρ.w m) : ℝ) : ℂ)) *
            (inner ℂ (ρ.ψ m) y * inner ℂ x (ρ.ψ m)) := by rw [hsq]
      _ = (((Real.sqrt (ρ.w m) : ℝ) : ℂ) * inner ℂ x (ρ.ψ m)) *
            (((Real.sqrt (ρ.w m) : ℝ) : ℂ) * inner ℂ (ρ.ψ m) y) := by ring
  rw [hL]
  exact hinner_sum.unique (inner_stateOp_hasSum ρ x y)

theorem purifyVec_unitary_freedom {κ : Type*} (b_B : HilbertBasis κ ℂ H_B)
    (ρ : StateMixture H_A) (e : ℕ → H_B) (he : Orthonormal ℂ e) (U_B : H_B ≃ₗᵢ[ℂ] H_B) :
    partialTraceB b_B
      (StateMixture.pure
        (tensorCLM_unitary (LinearIsometryEquiv.refl ℂ H_A) U_B (purifyVec ρ e he))
        (by rw [(tensorCLM_unitary _ _).norm_map, purifyVec_norm ρ e he])) =
      stateOp ρ := by
  let U := tensorCLM_unitary (LinearIsometryEquiv.refl ℂ H_A) U_B
  have hvec : U (purifyVec ρ e he) =
      purifyVec ρ (fun n => U_B (e n))
        (he.comp_linearIsometry U_B.toLinearIsometry) := by
    have h1 := (purifyVec_hasSum ρ e he).mapL U.toLinearIsometry.toContinuousLinearMap
    have h2 := purifyVec_hasSum ρ (fun n => U_B (e n)) (he.comp_linearIsometry U_B.toLinearIsometry)
    have hcongr : (fun n => U.toLinearIsometry.toContinuousLinearMap
        (((Real.sqrt (ρ.w n) : ℝ) : ℂ) • tensorPure (ρ.ψ n) (e n))) =
        fun n => ((Real.sqrt (ρ.w n) : ℝ) : ℂ) • tensorPure (ρ.ψ n) (U_B (e n)) := by
      ext n
      rw [map_smul, LinearIsometry.coe_toContinuousLinearMap]
      simp [U]
    rw [hcongr] at h1
    exact h1.unique h2
  have heq : StateMixture.pure (U (purifyVec ρ e he))
      (by rw [U.norm_map, purifyVec_norm ρ e he]) =
      StateMixture.pure (purifyVec ρ (fun n => U_B (e n))
        (he.comp_linearIsometry U_B.toLinearIsometry))
        (purifyVec_norm ρ _ _) := by
    simp only [hvec]
  rw [heq]
  exact partialTraceB_purifyVec b_B ρ (fun n => U_B (e n)) _

end Purification

section NoSignaling

variable {H_A H_B : Type*}
  [NormedAddCommGroup H_A] [InnerProductSpace ℂ H_A] [CompleteSpace H_A]
  [NormedAddCommGroup H_B] [InnerProductSpace ℂ H_B] [CompleteSpace H_B]

/-- Pushforward of a `StateMixture` under a linear isometry `U : H →ₗᵢ[ℂ] H`. -/
def StateMixture.map {H : Type*} [NormedAddCommGroup H] [InnerProductSpace ℂ H] [CompleteSpace H]
    (U : H →ₗᵢ[ℂ] H) (ρ : StateMixture H) : StateMixture H where
  w := ρ.w
  ψ := fun n => U (ρ.ψ n)
  hw := ρ.hw
  hsum := ρ.hsum
  hnorm := fun n => by rw [U.norm_map, ρ.hnorm n]

omit [CompleteSpace H_A] in
private lemma tensorRight_adjoint_local_unitary (U_B : H_B ≃ₗᵢ[ℂ] H_B) (z : H_A)
    (ψ : Completion (H_A ⊗[ℂ] H_B)) :
    (tensorRight z).adjoint (tensorCLM_unitary (LinearIsometryEquiv.refl ℂ H_A) U_B ψ) =
      U_B ((tensorRight z).adjoint ψ) := by
  apply ext_inner_left ℂ
  intro v
  let U := tensorCLM_unitary (LinearIsometryEquiv.refl ℂ H_A) U_B
  calc inner ℂ v ((tensorRight z).adjoint (U ψ))
      = inner ℂ (tensorPure z v) (U ψ) := by
          rw [ContinuousLinearMap.adjoint_inner_right, tensorRight_apply]
    _ = inner ℂ (U (tensorPure z (U_B.symm v))) (U ψ) := by
          simp [U]
    _ = inner ℂ (tensorPure z (U_B.symm v)) ψ := U.inner_map_map _ _
    _ = inner ℂ (U_B.symm v) ((tensorRight z).adjoint ψ) := by
          rw [← tensorRight_apply z (U_B.symm v), ← ContinuousLinearMap.adjoint_inner_right]
    _ = inner ℂ (U_B (U_B.symm v)) (U_B ((tensorRight z).adjoint ψ)) :=
          (U_B.inner_map_map _ _).symm
    _ = inner ℂ v (U_B ((tensorRight z).adjoint ψ)) := by simp

theorem no_signaling_local_unitary_partialTrace {κ : Type*} (b_B : HilbertBasis κ ℂ H_B)
    (U_B : H_B ≃ₗᵢ[ℂ] H_B) (ρ : StateMixture (Completion (H_A ⊗[ℂ] H_B))) :
    partialTraceB b_B
      (StateMixture.map (tensorCLM_unitary (LinearIsometryEquiv.refl ℂ H_A) U_B).toLinearIsometry ρ) =
      partialTraceB b_B ρ := by
  ext y
  apply ext_inner_left ℂ
  intro x
  rw [inner_partialTraceB_eq_tsum, inner_partialTraceB_eq_tsum]
  congr 1; ext n
  change (ρ.w n : ℂ) *
      inner ℂ ((tensorRight y).adjoint (tensorCLM_unitary (LinearIsometryEquiv.refl ℂ H_A) U_B (ρ.ψ n)))
        ((tensorRight x).adjoint (tensorCLM_unitary (LinearIsometryEquiv.refl ℂ H_A) U_B (ρ.ψ n))) =
      (ρ.w n : ℂ) *
      inner ℂ ((tensorRight y).adjoint (ρ.ψ n)) ((tensorRight x).adjoint (ρ.ψ n))
  rw [tensorRight_adjoint_local_unitary, tensorRight_adjoint_local_unitary, U_B.inner_map_map]

omit [CompleteSpace H_A] [CompleteSpace H_B] in
theorem no_signaling_local_unitary_expectation
    (U_B : H_B ≃ₗᵢ[ℂ] H_B) (ρ : StateMixture (Completion (H_A ⊗[ℂ] H_B)))
    (A : H_A →L[ℂ] H_A) :
    let U := tensorCLM_unitary (LinearIsometryEquiv.refl ℂ H_A) U_B
    let ρ' := StateMixture.map U.toLinearIsometry ρ
    ∑' n : ℕ, (ρ'.w n : ℂ) *
        inner ℂ (ρ'.ψ n) (tensorCLM A (ContinuousLinearMap.id ℂ H_B) (ρ'.ψ n)) =
      ∑' n : ℕ, (ρ.w n : ℂ) *
        inner ℂ (ρ.ψ n) (tensorCLM A (ContinuousLinearMap.id ℂ H_B) (ρ.ψ n)) := by
  intro U ρ'
  have hrefl : (LinearIsometryEquiv.refl ℂ H_A).toLinearIsometry.toContinuousLinearMap =
      ContinuousLinearMap.id ℂ H_A := by
    ext x; rfl
  have hcomm : U.toLinearIsometry.toContinuousLinearMap.comp
      (tensorCLM A (ContinuousLinearMap.id ℂ H_B)) =
      (tensorCLM A (ContinuousLinearMap.id ℂ H_B)).comp
        U.toLinearIsometry.toContinuousLinearMap := by
    rw [tensorCLM_unitary_toContinuousLinearMap, hrefl, ← tensorCLM_comp, ← tensorCLM_comp]
    simp
  congr 1; ext n
  dsimp [ρ', StateMixture.map]
  have happ := DFunLike.congr_fun hcomm (ρ.ψ n)
  simp only [ContinuousLinearMap.comp_apply, LinearIsometry.coe_toContinuousLinearMap,
    LinearIsometryEquiv.coe_toLinearIsometry] at happ
  rw [← happ, U.inner_map_map]

theorem no_signaling_local_unitary {κ : Type*} (b_B : HilbertBasis κ ℂ H_B)
    (U_B : H_B ≃ₗᵢ[ℂ] H_B) (ρ : StateMixture (Completion (H_A ⊗[ℂ] H_B))) :
    let U := tensorCLM_unitary (LinearIsometryEquiv.refl ℂ H_A) U_B
    let ρ' := StateMixture.map U.toLinearIsometry ρ
    partialTraceB b_B ρ' = partialTraceB b_B ρ ∧
      ∀ A : H_A →L[ℂ] H_A,
        ∑' n : ℕ, (ρ'.w n : ℂ) *
            inner ℂ (ρ'.ψ n) (tensorCLM A (ContinuousLinearMap.id ℂ H_B) (ρ'.ψ n)) =
          ∑' n : ℕ, (ρ.w n : ℂ) *
            inner ℂ (ρ.ψ n) (tensorCLM A (ContinuousLinearMap.id ℂ H_B) (ρ.ψ n)) :=
  ⟨no_signaling_local_unitary_partialTrace b_B U_B ρ,
    fun A => no_signaling_local_unitary_expectation U_B ρ A⟩

theorem no_signaling_local_luders
    (K : ClosedSubmodule ℂ H_B) (ρ : StateMixture (Completion (H_A ⊗[ℂ] H_B)))
    (A : H_A →L[ℂ] H_A) :
    let P₁ := tensorCLM (ContinuousLinearMap.id ℂ H_A) K.toSubmodule.starProjection
    let P₂ := tensorCLM (ContinuousLinearMap.id ℂ H_A) Kᗮ.toSubmodule.starProjection
    ∑' n : ℕ, (ρ.w n : ℂ) *
        (inner ℂ (P₁ (ρ.ψ n)) (tensorCLM A (ContinuousLinearMap.id ℂ H_B) (P₁ (ρ.ψ n))) +
         inner ℂ (P₂ (ρ.ψ n)) (tensorCLM A (ContinuousLinearMap.id ℂ H_B) (P₂ (ρ.ψ n)))) =
      ∑' n : ℕ, (ρ.w n : ℂ) *
        inner ℂ (ρ.ψ n) (tensorCLM A (ContinuousLinearMap.id ℂ H_B) (ρ.ψ n)) := by
  intro P₁ P₂
  let T_A := tensorCLM A (ContinuousLinearMap.id ℂ H_B)
  have hP₁_sa : P₁.adjoint = P₁ :=
    ContinuousLinearMap.isSelfAdjoint_iff'.mp (tensorCLM_starProjection_right_isSelfAdjoint K)
  have hP₂_sa : P₂.adjoint = P₂ :=
    ContinuousLinearMap.isSelfAdjoint_iff'.mp (tensorCLM_starProjection_right_isSelfAdjoint Kᗮ)
  have hP₁_idem : P₁.comp P₁ = P₁ := tensorCLM_starProjection_right_isIdempotentElem K
  have hP₂_idem : P₂.comp P₂ = P₂ := tensorCLM_starProjection_right_isIdempotentElem Kᗮ
  have hcomm1 : T_A.comp P₁ = P₁.comp T_A := by
    dsimp [T_A, P₁]
    rw [← tensorCLM_comp, ← tensorCLM_comp]
    simp
  have hcomm2 : T_A.comp P₂ = P₂.comp T_A := by
    dsimp [T_A, P₂]
    rw [← tensorCLM_comp, ← tensorCLM_comp]
    simp
  have hKorth : Kᗮ.toSubmodule.starProjection = (K.toSubmodule)ᗮ.starProjection := by
    ext z
    refine Submodule.eq_starProjection_of_mem_orthogonal
      (Kᗮ.toSubmodule.starProjection_apply_mem z) ?_
    exact Kᗮ.toSubmodule.sub_starProjection_mem_orthogonal z
  have hsumP : P₁ + P₂ = ContinuousLinearMap.id ℂ (Completion (H_A ⊗[ℂ] H_B)) := by
    have hK : K.toSubmodule.starProjection + Kᗮ.toSubmodule.starProjection =
        ContinuousLinearMap.id ℂ H_B := by
      rw [hKorth]
      exact (Submodule.id_eq_sum_starProjection_self_orthogonalComplement (K := K.toSubmodule)).symm
    change tensorCLM (ContinuousLinearMap.id ℂ H_A) K.toSubmodule.starProjection +
        tensorCLM (ContinuousLinearMap.id ℂ H_A) Kᗮ.toSubmodule.starProjection = _
    rw [← tensorCLM_add_right, hK, tensorCLM_id]
  have hop : P₁.comp (T_A.comp P₁) + P₂.comp (T_A.comp P₂) = T_A := by
    calc P₁.comp (T_A.comp P₁) + P₂.comp (T_A.comp P₂)
        = (P₁.comp T_A).comp P₁ + (P₂.comp T_A).comp P₂ := by
          simp only [ContinuousLinearMap.comp_assoc]
      _ = (T_A.comp P₁).comp P₁ + (T_A.comp P₂).comp P₂ := by
          rw [hcomm1, hcomm2]
      _ = T_A.comp (P₁.comp P₁) + T_A.comp (P₂.comp P₂) := by
          simp only [ContinuousLinearMap.comp_assoc]
      _ = T_A.comp P₁ + T_A.comp P₂ := by rw [hP₁_idem, hP₂_idem]
      _ = T_A.comp (P₁ + P₂) := by
          ext z; simp [ContinuousLinearMap.comp_apply]
      _ = T_A := by rw [hsumP]; ext z; simp
  congr 1; ext n
  congr 1
  calc inner ℂ (P₁ (ρ.ψ n)) (T_A (P₁ (ρ.ψ n))) + inner ℂ (P₂ (ρ.ψ n)) (T_A (P₂ (ρ.ψ n)))
      = inner ℂ (ρ.ψ n) (P₁.adjoint (T_A (P₁ (ρ.ψ n)))) +
          inner ℂ (ρ.ψ n) (P₂.adjoint (T_A (P₂ (ρ.ψ n)))) := by
          rw [ContinuousLinearMap.adjoint_inner_right, ContinuousLinearMap.adjoint_inner_right]
    _ = inner ℂ (ρ.ψ n) ((P₁.comp (T_A.comp P₁) + P₂.comp (T_A.comp P₂)) (ρ.ψ n)) := by
          rw [hP₁_sa, hP₂_sa]
          simp [ContinuousLinearMap.comp_apply, inner_add_right]
    _ = inner ℂ (ρ.ψ n) (T_A (ρ.ψ n)) := by rw [hop]

end NoSignaling

end DotProduct.QuantumInfo
