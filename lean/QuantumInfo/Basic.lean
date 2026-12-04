import Mathlib

/-!
# Shared Quantum Information Primitives

Lightweight shared definitions and lemmas for the Track 1 Quantum Information extension
of *A Dot Product Is All You Need*, importing only `Mathlib` so the extension modules
compile independently and bridge cleanly into `DotProduct`.
-/

namespace DotProduct.QuantumInfo

open Submodule UniformSpace
open scoped InnerProductSpace TensorProduct

section TensorHelpers

variable {E F : Type*}
  [NormedAddCommGroup E] [InnerProductSpace ℂ E]
  [NormedAddCommGroup F] [InnerProductSpace ℂ F]

/-- Elementary tensor embedded into the completed Hilbert tensor product
`UniformSpace.Completion (E ⊗[ℂ] F)`. -/
noncomputable abbrev tensorPure (x : E) (y : F) : Completion (E ⊗[ℂ] F) :=
  (x ⊗ₜ[ℂ] y : E ⊗[ℂ] F)

@[simp]
theorem inner_tensorPure (x₁ x₂ : E) (y₁ y₂ : F) :
    inner ℂ (tensorPure x₁ y₁) (tensorPure x₂ y₂) = inner ℂ x₁ x₂ * inner ℂ y₁ y₂ := by
  rw [tensorPure, tensorPure, Completion.inner_coe, TensorProduct.inner_tmul]

@[simp]
theorem norm_tensorPure (x : E) (y : F) :
    ‖tensorPure x y‖ = ‖x‖ * ‖y‖ := by
  have h : ‖tensorPure x y‖ ^ 2 = (‖x‖ * ‖y‖) ^ 2 := by
    have hi := inner_tensorPure x x y y
    simp only [inner_self_eq_norm_sq_to_K, RCLike.ofReal_eq_complex_ofReal] at hi
    have hre := congrArg Complex.re hi
    simp only [← Complex.ofReal_pow, ← Complex.ofReal_mul, Complex.ofReal_re] at hre
    linarith [mul_pow ‖x‖ ‖y‖ 2]
  exact (sq_eq_sq₀ (norm_nonneg _) (mul_nonneg (norm_nonneg _) (norm_nonneg _))).mp h

theorem tensorPure_add_left (x₁ x₂ : E) (y : F) :
    tensorPure (x₁ + x₂) y = tensorPure x₁ y + tensorPure x₂ y := by
  simp [tensorPure, TensorProduct.add_tmul, Completion.coe_add]

theorem tensorPure_add_right (x : E) (y₁ y₂ : F) :
    tensorPure x (y₁ + y₂) = tensorPure x y₁ + tensorPure x y₂ := by
  simp [tensorPure, TensorProduct.tmul_add, Completion.coe_add]

theorem tensorPure_smul_left (c : ℂ) (x : E) (y : F) :
    tensorPure (c • x) y = c • tensorPure x y := by
  rw [tensorPure, tensorPure, TensorProduct.smul_tmul, TensorProduct.tmul_smul, Completion.coe_smul]

theorem tensorPure_smul_right (c : ℂ) (x : E) (y : F) :
    tensorPure x (c • y) = c • tensorPure x y := by
  rw [tensorPure, tensorPure, TensorProduct.tmul_smul, Completion.coe_smul]

theorem dense_span_tensorPure :
    Dense (Submodule.span ℂ (Set.range fun p : E × F => tensorPure p.1 p.2) :
      Set (Completion (E ⊗[ℂ] F))) := by
  let S := Submodule.span ℂ (Set.range fun p : E × F => tensorPure p.1 p.2)
  let K := S.topologicalClosure
  apply dense_iff_topologicalClosure_eq_top.mpr
  apply top_unique
  intro z _
  change z ∈ K
  refine Completion.induction_on z S.isClosed_topologicalClosure fun t => ?_
  refine t.inductionOn (fun x y => S.le_topologicalClosure (subset_span ⟨(x, y), rfl⟩))
    (fun _ _ hs ht => ?_)
  simpa only [Completion.coe_add] using K.add_mem hs ht

end TensorHelpers

section Rays

/-- Closed ray `ℂ ∙ u` (the zero subspace when `u = 0`). -/
def ray {H : Type*} [NormedAddCommGroup H] [InnerProductSpace ℂ H] (u : H) :
    ClosedSubmodule ℂ H :=
  ⟨ℂ ∙ u, (ℂ ∙ u).closed_of_finiteDimensional⟩

end Rays

section StateMixtures

universe u

/-- A normal (countable convex) mixture of unit pure states `ψ n` with nonnegative weights
summing to `1`. Mirrors `DotProduct.NormalMixture` directly. -/
structure StateMixture (H : Type*) [NormedAddCommGroup H] [InnerProductSpace ℂ H]
    [CompleteSpace H] where
  w : ℕ → ℝ
  ψ : ℕ → H
  hw : ∀ n, 0 ≤ w n
  hsum : HasSum w 1
  hnorm : ∀ n, ‖ψ n‖ = 1

variable {H : Type u} [NormedAddCommGroup H] [InnerProductSpace ℂ H] [CompleteSpace H]

/-- Pure-state embedding of a unit vector `u` as a `StateMixture` supported at index `0`. -/
def StateMixture.pure (u : H) (hu : ‖u‖ = 1) : StateMixture H where
  w := fun n => if n = 0 then 1 else 0
  ψ := fun _ => u
  hw := fun n => by split_ifs <;> norm_num
  hsum := hasSum_ite_eq 0 (1 : ℝ)
  hnorm := fun _ => hu

private lemma stateOp_term_norm_le (ρ : StateMixture H) (x : H) (n : ℕ) :
    ‖(ρ.w n : ℂ) • (inner ℂ (ρ.ψ n) x • ρ.ψ n)‖ ≤ ρ.w n * ‖x‖ := by
  rw [norm_smul, norm_smul, Complex.norm_real, Real.norm_of_nonneg (ρ.hw n), ρ.hnorm n, mul_one]
  exact mul_le_mul_of_nonneg_left (by simpa [ρ.hnorm n] using norm_inner_le_norm (ρ.ψ n) x) (ρ.hw n)

private lemma stateOp_norm_summable (ρ : StateMixture H) (x : H) :
    Summable (fun n => ‖(ρ.w n : ℂ) • (inner ℂ (ρ.ψ n) x • ρ.ψ n)‖) :=
  Summable.of_nonneg_of_le (fun _ => norm_nonneg _)
    (stateOp_term_norm_le ρ x) (ρ.hsum.summable.mul_right ‖x‖)

/-- The rank-one series defining `stateOp ρ x` is norm-summable. -/
theorem stateOp_summable (ρ : StateMixture H) (x : H) :
    Summable (fun n => (ρ.w n : ℂ) • (inner ℂ (ρ.ψ n) x • ρ.ψ n)) :=
  (stateOp_norm_summable ρ x).of_norm

private lemma stateOp_tsum_norm_le (ρ : StateMixture H) (x : H) :
    ‖∑' n, (ρ.w n : ℂ) • (inner ℂ (ρ.ψ n) x • ρ.ψ n)‖ ≤ ‖x‖ := by
  calc ‖∑' n, (ρ.w n : ℂ) • (inner ℂ (ρ.ψ n) x • ρ.ψ n)‖
      ≤ ∑' n, ‖(ρ.w n : ℂ) • (inner ℂ (ρ.ψ n) x • ρ.ψ n)‖ :=
        norm_tsum_le_tsum_norm (stateOp_norm_summable ρ x)
    _ ≤ ∑' n, ρ.w n * ‖x‖ :=
        (stateOp_norm_summable ρ x).tsum_le_tsum (stateOp_term_norm_le ρ x)
          (ρ.hsum.summable.mul_right ‖x‖)
    _ = (∑' n, ρ.w n) * ‖x‖ := tsum_mul_right
    _ = ‖x‖ := by rw [ρ.hsum.tsum_eq, one_mul]

/-- Bounded density operator `ρ = ∑ w_n |ψ_n⟩⟨ψ_n|` associated with a `StateMixture`. -/
noncomputable def stateOp (ρ : StateMixture H) : H →L[ℂ] H :=
  LinearMap.mkContinuous
    { toFun := fun x => ∑' n, (ρ.w n : ℂ) • (inner ℂ (ρ.ψ n) x • ρ.ψ n)
      map_add' := fun x y => by
        simp only [inner_add_right, add_smul, smul_add]
        exact (stateOp_summable ρ x).tsum_add (stateOp_summable ρ y)
      map_smul' := fun c x => by
        simp only [RingHom.id_apply, inner_smul_right]
        have hs := ((stateOp_summable ρ x).hasSum.mapL (c • ContinuousLinearMap.id ℂ H)).tsum_eq
        refine Eq.trans ?_ hs
        congr 1; ext n
        simp only [smul_apply, ContinuousLinearMap.id_apply, smul_smul]
        congr 1; ring }
    1 (fun x => by simpa using stateOp_tsum_norm_le ρ x)

theorem stateOp_apply (ρ : StateMixture H) (x : H) :
    stateOp ρ x = ∑' n, (ρ.w n : ℂ) • (inner ℂ (ρ.ψ n) x • ρ.ψ n) := rfl

theorem stateOp_norm_le (ρ : StateMixture H) : ‖stateOp ρ‖ ≤ 1 :=
  LinearMap.mkContinuous_norm_le _ zero_le_one _

theorem inner_stateOp_hasSum (ρ : StateMixture H) (x y : H) :
    HasSum (fun n => (ρ.w n : ℂ) * (inner ℂ (ρ.ψ n) y * inner ℂ x (ρ.ψ n)))
      (inner ℂ x (stateOp ρ y)) := by
  have hs := (stateOp_summable ρ y).hasSum.mapL (innerSL ℂ x)
  change HasSum _ (inner ℂ x (stateOp ρ y)) at hs
  refine hs.congr_fun fun n => ?_
  simp

theorem stateOp_selfAdjoint (ρ : StateMixture H) (x y : H) :
    inner ℂ x (stateOp ρ y) = inner ℂ (stateOp ρ x) y := by
  rw [← (inner_stateOp_hasSum ρ x y).tsum_eq, ← inner_conj_symm (stateOp ρ x) y,
    ← ((inner_stateOp_hasSum ρ y x).map (starRingEnd ℂ) Complex.continuous_conj).tsum_eq]
  congr 1; ext n
  simp [map_mul, Complex.conj_ofReal, inner_conj_symm, mul_comm]

theorem stateOp_psd (ρ : StateMixture H) (x : H) :
    inner ℂ x (stateOp ρ x) = ((∑' n, ρ.w n * ‖inner ℂ (ρ.ψ n) x‖ ^ 2 : ℝ) : ℂ) := by
  rw [← (inner_stateOp_hasSum ρ x x).tsum_eq, Complex.ofReal_tsum]
  congr 1; ext n
  rw [← inner_conj_symm x (ρ.ψ n), Complex.mul_conj, Complex.normSq_eq_norm_sq]
  push_cast; ring

theorem stateOp_isPositive (ρ : StateMixture H) : (stateOp ρ).IsPositive :=
  (ContinuousLinearMap.isPositive_iff_complex (stateOp ρ)).mpr fun x => by
    rw [← stateOp_selfAdjoint, stateOp_psd]
    exact ⟨rfl, tsum_nonneg fun n => mul_nonneg (ρ.hw n) (sq_nonneg _)⟩

theorem stateOp_pure (u : H) (hu : ‖u‖ = 1) (x : H) :
    stateOp (StateMixture.pure u hu) x = inner ℂ u x • u := by
  rw [stateOp_apply]
  have h : (fun n => ((StateMixture.pure u hu).w n : ℂ) •
      (inner ℂ ((StateMixture.pure u hu).ψ n) x • (StateMixture.pure u hu).ψ n)) =
      fun n => if n = 0 then inner ℂ u x • u else 0 := by
    ext n; dsimp [StateMixture.pure]; split_ifs <;> simp
  rw [h, tsum_ite_eq]

/-- Event trace / mixed Born probability `Tr(ρ P_K) = ∑ w_n ‖P_K ψ_n‖²`. -/
noncomputable def stateMixTrace (ρ : StateMixture H) (K : ClosedSubmodule ℂ H) : ℝ :=
  ∑' n, ρ.w n * ‖K.toSubmodule.starProjection (ρ.ψ n)‖ ^ 2

private lemma stateMixTrace_term_le (ρ : StateMixture H) (K : ClosedSubmodule ℂ H) (n : ℕ) :
    ρ.w n * ‖K.toSubmodule.starProjection (ρ.ψ n)‖ ^ 2 ≤ ρ.w n := by
  have hle : ‖K.toSubmodule.starProjection (ρ.ψ n)‖ ≤ 1 := by
    simpa [ρ.hnorm n] using K.toSubmodule.norm_starProjection_apply_le (ρ.ψ n)
  exact mul_le_of_le_one_right (ρ.hw n) (by nlinarith [norm_nonneg (K.toSubmodule.starProjection (ρ.ψ n))])

theorem stateMixTrace_summable (ρ : StateMixture H) (K : ClosedSubmodule ℂ H) :
    Summable (fun n => ρ.w n * ‖K.toSubmodule.starProjection (ρ.ψ n)‖ ^ 2) :=
  Summable.of_nonneg_of_le (fun n => mul_nonneg (ρ.hw n) (sq_nonneg _))
    (stateMixTrace_term_le ρ K) ρ.hsum.summable

theorem stateMixTrace_nonneg (ρ : StateMixture H) (K : ClosedSubmodule ℂ H) :
    0 ≤ stateMixTrace ρ K :=
  tsum_nonneg fun n => mul_nonneg (ρ.hw n) (sq_nonneg _)

theorem stateMixTrace_le_one (ρ : StateMixture H) (K : ClosedSubmodule ℂ H) :
    stateMixTrace ρ K ≤ 1 :=
  ((stateMixTrace_summable ρ K).tsum_le_tsum (stateMixTrace_term_le ρ K) ρ.hsum.summable).trans_eq
    ρ.hsum.tsum_eq

theorem stateMixTrace_top (ρ : StateMixture H) : stateMixTrace ρ ⊤ = 1 := by
  simp [stateMixTrace, Submodule.starProjection_top, ρ.hnorm, ρ.hsum.tsum_eq]

theorem stateMixTrace_pure (u : H) (hu : ‖u‖ = 1) (K : ClosedSubmodule ℂ H) :
    stateMixTrace (StateMixture.pure u hu) K = ‖K.toSubmodule.starProjection u‖ ^ 2 := by
  unfold stateMixTrace
  have h : (fun n => (StateMixture.pure u hu).w n *
      ‖K.toSubmodule.starProjection ((StateMixture.pure u hu).ψ n)‖ ^ 2) =
      fun n => if n = 0 then ‖K.toSubmodule.starProjection u‖ ^ 2 else 0 := by
    ext n; dsimp [StateMixture.pure]; split_ifs <;> simp
  rw [h, tsum_ite_eq]

theorem stateMixTrace_ray (ρ : StateMixture H) {u : H} (hu : ‖u‖ = 1) :
    stateMixTrace ρ (ray u) = (inner ℂ u (stateOp ρ u)).re := by
  rw [stateOp_psd, Complex.ofReal_re]
  unfold stateMixTrace
  congr 1; ext n
  have hp : ‖(ray u).toSubmodule.starProjection (ρ.ψ n)‖ = ‖inner ℂ (ρ.ψ n) u‖ := by
    simp [ray, starProjection_singleton, norm_smul, hu, norm_inner_symm]
  rw [hp]

theorem stateOp_inner_eq_stateMixTrace_ray (ρ : StateMixture H) (x : H) :
    inner ℂ (stateOp ρ x) x = ((‖x‖ ^ 2 * stateMixTrace ρ (ray x) : ℝ) : ℂ) := by
  rw [← stateOp_selfAdjoint]
  by_cases hx : x = 0
  · subst hx; simp
  · let u : H := (‖x‖⁻¹ : ℂ) • x
    have hu : ‖u‖ = 1 := norm_smul_inv_norm hx
    have hnx : (‖x‖ : ℂ) ≠ 0 := by exact_mod_cast norm_ne_zero_iff.mpr hx
    have hxu : x = (‖x‖ : ℂ) • u := by
      simp [u, smul_smul, mul_inv_cancel₀ hnx]
    have hray : ray x = ray u := ClosedSubmodule.toSubmodule_injective <| by
      dsimp only [ray]; rw [hxu]
      exact Submodule.span_singleton_smul_eq hnx.isUnit u
    rw [hray, stateMixTrace_ray ρ hu]
    conv_lhs => rw [hxu]
    rw [map_smul, inner_smul_left, inner_smul_right, Complex.conj_ofReal, stateOp_psd,
      Complex.ofReal_re]
    set S : ℝ := ∑' n, ρ.w n * ‖inner ℂ (ρ.ψ n) u‖ ^ 2
    push_cast; ring

end StateMixtures

section OperatorTrace

open Submodule

variable {H : Type*} [NormedAddCommGroup H] [InnerProductSpace ℂ H] [CompleteSpace H]

omit [CompleteSpace H] in
lemma hilbertBasis_norm_sq_hasSum {ι : Type*} (b : HilbertBasis ι ℂ H) (x : H) :
    HasSum (fun i : ι => ‖inner ℂ (b i) x‖ ^ 2) (‖x‖ ^ 2) := by
  have h := b.hasSum_inner_mul_inner x x
  have hre : HasSum (fun i : ι => (inner ℂ x (b i) * inner ℂ (b i) x).re) (inner ℂ x x).re :=
    h.map Complex.reCLM.toAddMonoidHom Complex.continuous_re
  have h1 : (inner ℂ x x).re = ‖x‖ ^ 2 := by
    rw [inner_self_eq_norm_sq_to_K, RCLike.ofReal_eq_complex_ofReal, ← Complex.ofReal_pow,
      Complex.ofReal_re]
  rw [h1] at hre
  refine hre.congr_fun fun i => ?_
  rw [mul_comm, ← inner_conj_symm x (b i), Complex.mul_conj, Complex.normSq_eq_norm_sq,
    Complex.ofReal_re]

lemma double_stateTrace_summable {ι : Type*} (b : HilbertBasis ι ℂ H)
    (ρ : StateMixture H) (B : H →L[ℂ] H) :
    Summable (fun p : ℕ × ι =>
      (ρ.w p.1 : ℂ) * (inner ℂ (B.adjoint (ρ.ψ p.1)) (b p.2) * inner ℂ (b p.2) (ρ.ψ p.1))) := by
  refine Summable.of_norm ?_
  rw [summable_prod_of_nonneg (fun _ => norm_nonneg _)]
  have hbound : ∀ n i,
      ‖(ρ.w n : ℂ) * (inner ℂ (B.adjoint (ρ.ψ n)) (b i) * inner ℂ (b i) (ρ.ψ n))‖ ≤
        ρ.w n * ((‖inner ℂ (b i) (B.adjoint (ρ.ψ n))‖ ^ 2 + ‖inner ℂ (b i) (ρ.ψ n)‖ ^ 2) / 2) := by
    intro n i
    rw [norm_mul, norm_mul, Complex.norm_real, Real.norm_of_nonneg (ρ.hw n),
      norm_inner_symm (B.adjoint (ρ.ψ n)) (b i)]
    refine mul_le_mul_of_nonneg_left ?_ (ρ.hw n)
    nlinarith [sq_nonneg (‖inner ℂ (b i) (B.adjoint (ρ.ψ n))‖ - ‖inner ℂ (b i) (ρ.ψ n)‖)]
  have hinner_sum : ∀ n, Summable (fun i : ι =>
      ‖(ρ.w n : ℂ) * (inner ℂ (B.adjoint (ρ.ψ n)) (b i) * inner ℂ (b i) (ρ.ψ n))‖) := fun n => by
    have hmaj : Summable (fun i : ι =>
        ρ.w n * ((‖inner ℂ (b i) (B.adjoint (ρ.ψ n))‖ ^ 2 + ‖inner ℂ (b i) (ρ.ψ n)‖ ^ 2) / 2)) :=
      (((hilbertBasis_norm_sq_hasSum b (B.adjoint (ρ.ψ n))).summable.add
        (hilbertBasis_norm_sq_hasSum b (ρ.ψ n)).summable).div_const 2).mul_left (ρ.w n)
    exact Summable.of_nonneg_of_le (fun _ => norm_nonneg _) (hbound n) hmaj
  refine ⟨hinner_sum, ?_⟩
  refine Summable.of_nonneg_of_le (fun n => tsum_nonneg fun _ => norm_nonneg _) (fun n => ?_)
    (ρ.hsum.summable.mul_right ((‖B‖ ^ 2 + 1) / 2))
  have hmaj_has : HasSum (fun i : ι =>
      ρ.w n * ((‖inner ℂ (b i) (B.adjoint (ρ.ψ n))‖ ^ 2 + ‖inner ℂ (b i) (ρ.ψ n)‖ ^ 2) / 2))
      (ρ.w n * ((‖B.adjoint (ρ.ψ n)‖ ^ 2 + ‖ρ.ψ n‖ ^ 2) / 2)) :=
    (((hilbertBasis_norm_sq_hasSum b (B.adjoint (ρ.ψ n))).add
      (hilbertBasis_norm_sq_hasSum b (ρ.ψ n))).div_const 2).mul_left (ρ.w n)
  have hle1 : (∑' i : ι, ‖(ρ.w n : ℂ) *
      (inner ℂ (B.adjoint (ρ.ψ n)) (b i) * inner ℂ (b i) (ρ.ψ n))‖) ≤
      ρ.w n * ((‖B.adjoint (ρ.ψ n)‖ ^ 2 + ‖ρ.ψ n‖ ^ 2) / 2) :=
    ((hinner_sum n).tsum_le_tsum (hbound n) hmaj_has.summable).trans_eq hmaj_has.tsum_eq
  have hadj : ‖B.adjoint (ρ.ψ n)‖ ≤ ‖B‖ := by
    calc ‖B.adjoint (ρ.ψ n)‖ ≤ ‖B.adjoint‖ * ‖ρ.ψ n‖ := B.adjoint.le_opNorm _
      _ = ‖B‖ := by rw [LinearIsometryEquiv.norm_map, ρ.hnorm n, mul_one]
  have hadj_sq : ‖B.adjoint (ρ.ψ n)‖ ^ 2 ≤ ‖B‖ ^ 2 :=
    pow_le_pow_left₀ (norm_nonneg _) hadj 2
  calc (∑' i : ι, ‖(ρ.w n : ℂ) *
        (inner ℂ (B.adjoint (ρ.ψ n)) (b i) * inner ℂ (b i) (ρ.ψ n))‖)
      ≤ ρ.w n * ((‖B.adjoint (ρ.ψ n)‖ ^ 2 + ‖ρ.ψ n‖ ^ 2) / 2) := hle1
    _ ≤ ρ.w n * ((‖B‖ ^ 2 + 1) / 2) := by
        rw [ρ.hnorm n, one_pow]
        exact mul_le_mul_of_nonneg_left (by linarith) (ρ.hw n)

/-- General Hilbert-space operator trace formula for a `StateMixture` `ρ` and any bounded
operator `B : H →L[ℂ] H`: `HasSum (fun i => ⟨b_i, ρ B b_i⟩) (∑' n, w_n ⟨ψ_n, B ψ_n⟩)`. -/
theorem stateOp_bounded_trace_hasSum {ι : Type*} (b : HilbertBasis ι ℂ H)
    (ρ : StateMixture H) (B : H →L[ℂ] H) :
    HasSum (fun i : ι => inner ℂ (b i) (stateOp ρ (B (b i))))
      (∑' n : ℕ, (ρ.w n : ℂ) * inner ℂ (ρ.ψ n) (B (ρ.ψ n))) := by
  let f : ℕ × ι → ℂ := fun p =>
    (ρ.w p.1 : ℂ) * (inner ℂ (B.adjoint (ρ.ψ p.1)) (b p.2) * inner ℂ (b p.2) (ρ.ψ p.1))
  have hf : Summable f := double_stateTrace_summable b ρ B
  have h_by_n : HasSum (fun n : ℕ => (ρ.w n : ℂ) * inner ℂ (ρ.ψ n) (B (ρ.ψ n))) (∑' p, f p) :=
    hf.hasSum.prod_fiberwise fun n => by
      have h := (b.hasSum_inner_mul_inner (B.adjoint (ρ.ψ n)) (ρ.ψ n)).mul_left (ρ.w n : ℂ)
      rwa [ContinuousLinearMap.adjoint_inner_left] at h
  have hswap : HasSum (fun p : ι × ℕ => f p.swap) (∑' p, f p) :=
    (Equiv.prodComm ι ℕ).hasSum_iff.mpr hf.hasSum
  have h_by_i : HasSum (fun i : ι => inner ℂ (b i) (stateOp ρ (B (b i)))) (∑' p, f p) :=
    hswap.prod_fiberwise fun i =>
      (inner_stateOp_hasSum ρ (b i) (B (b i))).congr_fun fun n => by
        dsimp only [f, Prod.swap]
        rw [ContinuousLinearMap.adjoint_inner_left]
  rwa [h_by_n.tsum_eq]

theorem stateOp_bounded_trace_summable {ι : Type*} (b : HilbertBasis ι ℂ H)
    (ρ : StateMixture H) (B : H →L[ℂ] H) :
    Summable (fun i : ι => inner ℂ (b i) (stateOp ρ (B (b i)))) :=
  (stateOp_bounded_trace_hasSum b ρ B).summable

theorem stateOp_bounded_trace_eq {ι : Type*} (b : HilbertBasis ι ℂ H)
    (ρ : StateMixture H) (B : H →L[ℂ] H) :
    ∑' i : ι, inner ℂ (b i) (stateOp ρ (B (b i))) =
      ∑' n : ℕ, (ρ.w n : ℂ) * inner ℂ (ρ.ψ n) (B (ρ.ψ n)) :=
  (stateOp_bounded_trace_hasSum b ρ B).tsum_eq

theorem stateOp_basis_trace_eq_stateMixTrace {ι : Type*} (b : HilbertBasis ι ℂ H)
    (ρ : StateMixture H) (K : ClosedSubmodule ℂ H) :
    ∑' i : ι, inner ℂ (b i) (stateOp ρ (K.toSubmodule.starProjection (b i))) =
      (stateMixTrace ρ K : ℂ) := by
  rw [stateOp_bounded_trace_eq b ρ K.toSubmodule.starProjection, stateMixTrace, Complex.ofReal_tsum]
  congr 1; ext n
  have hp : inner ℂ (ρ.ψ n) (K.toSubmodule.starProjection (ρ.ψ n)) =
      ((‖K.toSubmodule.starProjection (ρ.ψ n)‖ ^ 2 : ℝ) : ℂ) := by
    have hidem : K.toSubmodule.starProjection (K.toSubmodule.starProjection (ρ.ψ n)) =
        K.toSubmodule.starProjection (ρ.ψ n) :=
      Submodule.starProjection_eq_self_iff.mpr (K.toSubmodule.starProjection_apply_mem (ρ.ψ n))
    calc inner ℂ (ρ.ψ n) (K.toSubmodule.starProjection (ρ.ψ n))
        = inner ℂ (ρ.ψ n) (K.toSubmodule.starProjection (K.toSubmodule.starProjection (ρ.ψ n))) := by
          rw [hidem]
      _ = inner ℂ (K.toSubmodule.starProjection (ρ.ψ n)) (K.toSubmodule.starProjection (ρ.ψ n)) :=
          (K.toSubmodule.inner_starProjection_left_eq_right _ _).symm
      _ = ((‖K.toSubmodule.starProjection (ρ.ψ n)‖ ^ 2 : ℝ) : ℂ) := by
          rw [inner_self_eq_norm_sq_to_K, RCLike.ofReal_eq_complex_ofReal, ← Complex.ofReal_pow]
  rw [hp]
  push_cast; rfl

theorem stateOp_basis_trace_eq_one {ι : Type*} (b : HilbertBasis ι ℂ H)
    (ρ : StateMixture H) :
    ∑' i : ι, inner ℂ (b i) (stateOp ρ (b i)) = 1 := by
  have h := stateOp_bounded_trace_eq b ρ (ContinuousLinearMap.id ℂ H)
  simp only [ContinuousLinearMap.id_apply] at h
  rw [h]
  have hnorm : (fun n => (ρ.w n : ℂ) * inner ℂ (ρ.ψ n) (ρ.ψ n)) = fun n => (ρ.w n : ℂ) := by
    ext n
    rw [inner_self_eq_norm_sq_to_K, ρ.hnorm n]; simp
  rw [hnorm, ← Complex.ofReal_tsum, ρ.hsum.tsum_eq, Complex.ofReal_one]

end OperatorTrace

end DotProduct.QuantumInfo
