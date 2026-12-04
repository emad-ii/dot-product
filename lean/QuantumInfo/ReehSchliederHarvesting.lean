import A_Dot_Product_Is_All_You_Need_Final
import QuantumInfo.Basic
import QuantumInfo.RelativeEntropy

/-!
# Reeh–Schlieder Theorem, Vacuum Fluctuations, and Unruh–DeWitt Entanglement Harvesting

Formalizes:
1. **Reeh–Schlieder Positive-Energy Analyticity & Time-Interval Cyclicity:**
   - `holomorphic_upperHalfPlane_zero_on_interval`: Schwarz reflection + Morera + identity theorem
     for functions holomorphic on `{0 < Im z}`, continuous on `{0 ≤ Im z}`, and vanishing on a
     real open interval `(a, b)`.
   - `reeh_schlieder_spectral_interval`: Spectral analyticity for finite Borel measures on `[0, ∞)`.
   - `fockUnitary_inner_eq_fockTranslationMeasure`: Matrix coefficient identity connecting
     `DotProduct.fockUnitary` to `DotProduct.Extension.fockTranslationMeasure`.
   - `reeh_schlieder_time_interval_fock`: Instantiation on `DotProduct.momentumFock` showing that
     the time-interval span `(a, b)` has the same closed linear span as all times `ℝ`.
2. **Separating Vacuum & Strict Local Vacuum Fluctuations:**
   - `vacuum_separating_of_cyclic_commuting`: A bounded operator commuting with a cyclic family
     and annihilating the vacuum vanishes identically.
   - `local_proj_vacuum_pos`: Every nonzero local projection commuting with a cyclic family has
     strictly positive vacuum expectation `0 < ‖P_K Ω‖²`.
3. **Strict Positivity of Spacelike Vacuum Correlations:**
   - `physicalHeatKernel_pos_of_pos`: Strict positivity and reality of `physicalHeatKernel` at `w > 0`.
   - `spacelike_vacuum_correlation_pos`: Strict positivity of the spacelike vacuum two-point
     correlation `Re ⟨Ω, W(f) W(g) Ω⟩ > 0` for nonzero nonnegative compactly supported real tests.
4. **Peres–Horodecki PPT Criterion & Unruh–DeWitt Vacuum Entanglement Harvesting:**
   - `partialTransposeB`, `IsSeparable2Qubit`, `ppt_of_separable`, `entangled_of_not_ppt`.
   - `udwDensityMat`, `udwDensityMat_trace_one`, `udwDensityMat_posSemidef`,
     `udw_harvesting_not_ppt`, and `udw_harvesting_entangled`.
-/

namespace DotProduct.QuantumInfo

open MeasureTheory Filter Set Complex Matrix
open scoped InnerProductSpace Topology SchwartzMap ComplexOrder Kronecker Interval

section Part1_ReehSchlieder

private noncomputable def rectBoundary (f : ℂ → ℂ) (x₁ x₂ y₁ y₂ : ℝ) : ℂ :=
  (∫ x in x₁..x₂, (f (x + y₁ * I) - f (x + y₂ * I))) +
    I * (∫ y in y₁..y₂, (f (x₂ + y * I) - f (x₁ + y * I)))

private lemma wedgeIntegral_add_eq_rectBoundary {f : ℂ → ℂ} {z w : ℂ}
    (hf : ContinuousOn f (Rectangle z w)) :
    wedgeIntegral z w f + wedgeIntegral w z f = rectBoundary f z.re w.re z.im w.im := by
  have hx₁ : IntervalIntegrable (fun x : ℝ => f (x + z.im * I)) volume z.re w.re := by
    refine (hf.comp (by fun_prop) fun x hx => ?_).intervalIntegrable
    simpa [Rectangle, mem_reProdIm] using And.intro hx (left_mem_uIcc (a := z.im) (b := w.im))
  have hx₂ : IntervalIntegrable (fun x : ℝ => f (x + w.im * I)) volume z.re w.re := by
    refine (hf.comp (by fun_prop) fun x hx => ?_).intervalIntegrable
    simpa [Rectangle, mem_reProdIm] using And.intro hx (right_mem_uIcc (a := z.im) (b := w.im))
  have hy₁ : IntervalIntegrable (fun y : ℝ => f (w.re + y * I)) volume z.im w.im := by
    refine (hf.comp (by fun_prop) fun y hy => ?_).intervalIntegrable
    simpa [Rectangle, mem_reProdIm] using And.intro (right_mem_uIcc (a := z.re) (b := w.re)) hy
  have hy₂ : IntervalIntegrable (fun y : ℝ => f (z.re + y * I)) volume z.im w.im := by
    refine (hf.comp (by fun_prop) fun y hy => ?_).intervalIntegrable
    simpa [Rectangle, mem_reProdIm] using And.intro (left_mem_uIcc (a := z.re) (b := w.re)) hy
  rw [wedgeIntegral_add_wedgeIntegral_eq, rectBoundary,
    intervalIntegral.integral_sub hx₁ hx₂, intervalIntegral.integral_sub hy₁ hy₂]
  simp only [smul_eq_mul]
  ring

private lemma rectBoundary_swap_y (f : ℂ → ℂ) (x₁ x₂ y₁ y₂ : ℝ) :
    rectBoundary f x₁ x₂ y₁ y₂ = -rectBoundary f x₁ x₂ y₂ y₁ := by
  unfold rectBoundary
  rw [intervalIntegral.integral_symm y₁ y₂]
  have hsub : (∫ x in x₁..x₂, f (x + y₁ * I) - f (x + y₂ * I)) =
      -(∫ x in x₁..x₂, f (x + y₂ * I) - f (x + y₁ * I)) := by
    rw [← intervalIntegral.integral_neg]
    congr 1; ext x; ring
  rw [hsub]
  ring

private lemma rectBoundary_split_y {f : ℂ → ℂ} {x₁ x₂ y₁ y₀ y₂ : ℝ}
    (hf : ContinuousOn f (uIcc x₁ x₂ ×ℂ (uIcc y₁ y₀ ∪ uIcc y₀ y₂))) :
    rectBoundary f x₁ x₂ y₁ y₂ = rectBoundary f x₁ x₂ y₁ y₀ + rectBoundary f x₁ x₂ y₀ y₂ := by
  have hx (y : ℝ) (hy : y ∈ uIcc y₁ y₀ ∪ uIcc y₀ y₂) :
      IntervalIntegrable (fun x : ℝ => f (x + y * I)) volume x₁ x₂ := by
    refine (hf.comp (by fun_prop) fun x hx => ?_).intervalIntegrable
    simpa [mem_reProdIm] using And.intro hx hy
  have hx₁₀ : IntervalIntegrable (fun x : ℝ => f (x + y₁ * I) - f (x + y₀ * I)) volume x₁ x₂ :=
    (hx y₁ (Or.inl left_mem_uIcc)).sub (hx y₀ (Or.inl right_mem_uIcc))
  have hx₀₂ : IntervalIntegrable (fun x : ℝ => f (x + y₀ * I) - f (x + y₂ * I)) volume x₁ x₂ :=
    (hx y₀ (Or.inr left_mem_uIcc)).sub (hx y₂ (Or.inr right_mem_uIcc))
  have hy_sub (x : ℝ) (hxmem : x ∈ uIcc x₁ x₂) {a b : ℝ} (hab : uIcc a b ⊆ uIcc y₁ y₀ ∪ uIcc y₀ y₂) :
      IntervalIntegrable (fun y : ℝ => f (x + y * I)) volume a b := by
    refine (hf.comp (by fun_prop) fun y hy => ?_).intervalIntegrable
    simpa [mem_reProdIm] using And.intro hxmem (hab hy)
  have hy₁₀ : IntervalIntegrable (fun y : ℝ => f (x₂ + y * I) - f (x₁ + y * I)) volume y₁ y₀ :=
    (hy_sub x₂ right_mem_uIcc subset_union_left).sub
      (hy_sub x₁ left_mem_uIcc subset_union_left)
  have hy₀₂ : IntervalIntegrable (fun y : ℝ => f (x₂ + y * I) - f (x₁ + y * I)) volume y₀ y₂ :=
    (hy_sub x₂ right_mem_uIcc subset_union_right).sub
      (hy_sub x₁ left_mem_uIcc subset_union_right)
  unfold rectBoundary
  have htop : (∫ x in x₁..x₂, f (x + y₁ * I) - f (x + y₂ * I)) =
      (∫ x in x₁..x₂, f (x + y₁ * I) - f (x + y₀ * I)) +
        (∫ x in x₁..x₂, f (x + y₀ * I) - f (x + y₂ * I)) := by
    rw [← intervalIntegral.integral_add hx₁₀ hx₀₂]
    congr 1; ext x; ring
  have hside : (∫ y in y₁..y₂, f (x₂ + y * I) - f (x₁ + y * I)) =
      (∫ y in y₁..y₀, f (x₂ + y * I) - f (x₁ + y * I)) +
        (∫ y in y₀..y₂, f (x₂ + y * I) - f (x₁ + y * I)) :=
    (intervalIntegral.integral_add_adjacent_intervals hy₁₀ hy₀₂).symm
  rw [htop, hside]
  ring

private lemma hasDerivAt_conj_comp_conj {F : ℂ → ℂ} {z f' : ℂ}
    (hF : HasDerivAt F f' (star z)) :
    HasDerivAt (fun w : ℂ => star (F (star w))) (star f') z := by
  rw [hasDerivAt_iff_isLittleO] at hF ⊢
  have hstar_tend : Tendsto (star : ℂ → ℂ) (𝓝 z) (𝓝 (star z)) :=
    continuous_star.continuousAt
  have hcomp := (hF.comp_tendsto hstar_tend).norm_left.norm_right
  rw [← Asymptotics.isLittleO_norm_left, ← Asymptotics.isLittleO_norm_right]
  refine hcomp.congr (fun w => ?_) (fun w => ?_)
  · have h1 : star (F (star w)) - star (F (star z)) - (w - z) • star f' =
        star (F (star w) - F (star z) - (star w - star z) • f') := by
      simp only [smul_eq_mul, star_sub, star_mul, star_star]
      ring
    rw [Function.comp_apply, h1, norm_star]
  · rw [Function.comp_apply, ← star_sub, norm_star]

/-- **Reeh–Schlieder Positive-Energy Analyticity (Schwarz Reflection + Morera):**
If `F : ℂ → ℂ` is holomorphic on the open upper half-plane `{z | 0 < z.im}`,
continuous up to the real boundary `{z | 0 ≤ z.im}`, and vanishes on an open real
interval `(a, b)` (`a < b`), then `F` vanishes identically on `{z | 0 ≤ z.im}`. -/
theorem holomorphic_upperHalfPlane_zero_on_interval {F : ℂ → ℂ} {a b : ℝ}
    (hab : a < b)
    (hdiff : DifferentiableOn ℂ F {z : ℂ | 0 < z.im})
    (hcont : ContinuousOn F {z : ℂ | 0 ≤ z.im})
    (hzero : ∀ t ∈ Set.Ioo a b, F (t : ℂ) = 0) :
    ∀ z : ℂ, 0 ≤ z.im → F z = 0 := by
  let U : Set ℂ := {z : ℂ | 0 < z.im} ∪ {z : ℂ | z.im < 0} ∪ {z : ℂ | a < z.re ∧ z.re < b}
  have hU_open : IsOpen U :=
    ((isOpen_lt continuous_const continuous_im).union
      (isOpen_lt continuous_im continuous_const)).union
      ((isOpen_lt continuous_const continuous_re).inter
        (isOpen_lt continuous_re continuous_const))
  have hU_preconn : IsPreconnected U := by
    let Upos : Set ℂ := {z : ℂ | 0 < z.im}
    let Uneg : Set ℂ := {z : ℂ | z.im < 0}
    let M : Set ℂ := {z : ℂ | a < z.re ∧ z.re < b}
    have hconv_pos : Convex ℝ Upos := by
      intro x hx y hy c d hc hd hcd
      change 0 < x.im at hx; change 0 < y.im at hy
      change 0 < (c • x + d • y).im
      simp only [Complex.add_im, Complex.real_smul, Complex.mul_im, Complex.ofReal_re,
        Complex.ofReal_im, zero_mul, add_zero]
      rcases eq_or_lt_of_le hc with rfl | hc'
      · have hd' : d = 1 := by linarith
        simpa [hd'] using hy
      · have hdy : 0 ≤ d * y.im := mul_nonneg hd hy.le
        nlinarith
    have hconv_neg : Convex ℝ Uneg := by
      intro x hx y hy c d hc hd hcd
      change x.im < 0 at hx; change y.im < 0 at hy
      change (c • x + d • y).im < 0
      simp only [Complex.add_im, Complex.real_smul, Complex.mul_im, Complex.ofReal_re,
        Complex.ofReal_im, zero_mul, add_zero]
      rcases eq_or_lt_of_le hc with rfl | hc'
      · have hd' : d = 1 := by linarith
        simpa [hd'] using hy
      · have hdy : d * y.im ≤ 0 := mul_nonpos_of_nonneg_of_nonpos hd hy.le
        nlinarith
    have hconvM : Convex ℝ M := by
      intro x hx y hy c d hc hd hcd
      change a < x.re ∧ x.re < b at hx
      change a < y.re ∧ y.re < b at hy
      refine ⟨?_, ?_⟩
      · simp only [Complex.add_re, Complex.real_smul, Complex.mul_re, Complex.ofReal_re,
          Complex.ofReal_im, zero_mul, sub_zero]
        rcases eq_or_lt_of_le hc with rfl | hc'
        · have hd' : d = 1 := by linarith
          simpa [hd'] using hy.1
        · have h1 : c * a < c * x.re := mul_lt_mul_of_pos_left hx.1 hc'
          have h2 : d * a ≤ d * y.re := mul_le_mul_of_nonneg_left hy.1.le hd
          have hca : c * a + d * a = a := by linear_combination a * hcd
          linarith
      · simp only [Complex.add_re, Complex.real_smul, Complex.mul_re, Complex.ofReal_re,
          Complex.ofReal_im, zero_mul, sub_zero]
        rcases eq_or_lt_of_le hc with rfl | hc'
        · have hd' : d = 1 := by linarith
          simpa [hd'] using hy.2
        · have h1 : c * x.re < c * b := mul_lt_mul_of_pos_left hx.2 hc'
          have h2 : d * y.re ≤ d * b := mul_le_mul_of_nonneg_left hy.2.le hd
          have hcb : c * b + d * b = b := by linear_combination b * hcd
          linarith
    have hUposM : IsPreconnected (Upos ∪ M) := by
      refine hconv_pos.isPreconnected.union (((a + b) / 2 : ℝ) + I) ?_ ?_ hconvM.isPreconnected
      · simp [Upos]
      · simp [M]; constructor <;> linarith
    have hU_eq : U = (Upos ∪ M) ∪ Uneg := by
      ext z; simp only [U, Upos, Uneg, M, mem_union]; tauto
    rw [hU_eq]
    refine hUposM.union (((a + b) / 2 : ℝ) - I) ?_ ?_ hconv_neg.isPreconnected
    · right; simp [M]; constructor <;> linarith
    · simp [Uneg]
  let G : ℂ → ℂ := fun z => if 0 ≤ z.im then F z else star (F (star z))
  have hG_eq_pos : ∀ z : ℂ, 0 ≤ z.im → G z = F z := fun z hz => by
    dsimp only [G]; split_ifs; rfl
  have hG_eq_neg_on_U : ∀ z ∈ U, z.im ≤ 0 → G z = star (F (star z)) := by
    intro z hz hzim
    by_cases hz0 : z.im = 0
    · have hzM : a < z.re ∧ z.re < b := by
        rcases hz with (h | h) | h
        · change 0 < z.im at h; linarith
        · change z.im < 0 at h; linarith
        · exact h
      have hz_real : z = (z.re : ℂ) := Complex.ext rfl (by simp [hz0])
      rw [hG_eq_pos z (le_of_eq hz0.symm), hz_real]
      simp [hzero z.re hzM]
    · dsimp only [G]
      split_ifs with h
      · exact absurd (lt_of_le_of_ne hzim hz0) (not_lt.mpr h)
      · rfl
  have hG_cont : ContinuousOn G U := by
    have h1 : ContinuousOn G (U ∩ {z : ℂ | 0 ≤ z.im}) :=
      (hcont.mono inter_subset_right).congr fun z hz => hG_eq_pos z hz.2
    have h2 : ContinuousOn G (U ∩ {z : ℂ | z.im ≤ 0}) := by
      have hstar_cont : ContinuousOn (fun z : ℂ => star (F (star z))) {z : ℂ | z.im ≤ 0} :=
        continuous_star.continuousOn.comp
          (hcont.comp continuous_star.continuousOn fun z hz => by
            change z.im ≤ 0 at hz
            change 0 ≤ (star z).im
            simpa using neg_nonneg.mpr hz)
          (mapsTo_univ _ _)
      exact (hstar_cont.mono inter_subset_right).congr fun z hz => hG_eq_neg_on_U z hz.1 hz.2
    intro z hz
    rcases lt_trichotomy z.im 0 with hlt | heq | hgt
    · have hnhds : {w : ℂ | w.im < 0} ∈ 𝓝 z :=
        (isOpen_lt continuous_im continuous_const).mem_nhds hlt
      have hle_set : {w : ℂ | w.im < 0} ⊆ {w : ℂ | w.im ≤ 0} :=
        fun w (hw : w.im < 0) => le_of_lt hw
      have hsub : U ∩ {w : ℂ | w.im ≤ 0} ∈ 𝓝[U] z :=
        inter_mem_nhdsWithin U (mem_of_superset hnhds hle_set)
      exact (h2 z ⟨hz, le_of_lt hlt⟩).mono_of_mem_nhdsWithin hsub
    · have hc1 : ContinuousWithinAt G (U ∩ {w : ℂ | 0 ≤ w.im}) z := h1 z ⟨hz, le_of_eq heq.symm⟩
      have hc2 : ContinuousWithinAt G (U ∩ {w : ℂ | w.im ≤ 0}) z := h2 z ⟨hz, le_of_eq heq⟩
      have hunion : (U ∩ {w : ℂ | 0 ≤ w.im}) ∪ (U ∩ {w : ℂ | w.im ≤ 0}) = U := by
        ext w; simp only [mem_union, mem_inter_iff, mem_ofPred_eq]
        constructor
        · rintro (⟨hw, _⟩ | ⟨hw, _⟩) <;> exact hw
        · intro hw
          rcases le_total 0 w.im with h | h
          · exact Or.inl ⟨hw, h⟩
          · exact Or.inr ⟨hw, h⟩
      rw [← hunion]
      exact hc1.union hc2
    · have hnhds : {w : ℂ | 0 < w.im} ∈ 𝓝 z :=
        (isOpen_lt continuous_const continuous_im).mem_nhds hgt
      have hle_set : {w : ℂ | 0 < w.im} ⊆ {w : ℂ | 0 ≤ w.im} :=
        fun w (hw : 0 < w.im) => le_of_lt hw
      have hsub : U ∩ {w : ℂ | 0 ≤ w.im} ∈ 𝓝[U] z :=
        inter_mem_nhdsWithin U (mem_of_superset hnhds hle_set)
      exact (h1 z ⟨hz, le_of_lt hgt⟩).mono_of_mem_nhdsWithin hsub
  have hG_diff_pos : DifferentiableOn ℂ G {z : ℂ | 0 < z.im} :=
    hdiff.congr fun z hz => hG_eq_pos z (le_of_lt hz)
  have hG_diff_neg : DifferentiableOn ℂ G {z : ℂ | z.im < 0} := by
    intro z hz
    change z.im < 0 at hz
    have hstar_mem : star z ∈ {w : ℂ | 0 < w.im} := by simpa using neg_pos.mpr hz
    have hF_deriv : DifferentiableAt ℂ F (star z) :=
      hdiff.differentiableAt ((isOpen_lt continuous_const continuous_im).mem_nhds hstar_mem)
    have hG_deriv : HasDerivAt (fun w : ℂ => star (F (star w))) (star (deriv F (star z))) z :=
      hasDerivAt_conj_comp_conj hF_deriv.hasDerivAt
    have hnhds : {w : ℂ | w.im < 0} ∈ 𝓝 z :=
      (isOpen_lt continuous_im continuous_const).mem_nhds hz
    refine (hG_deriv.differentiableAt.differentiableWithinAt).congr_of_eventuallyEq
      (by
        filter_upwards [nhdsWithin_le_nhds hnhds] with w (hw : w.im < 0)
        dsimp only [G]; split_ifs with h
        · exact absurd hw (not_lt.mpr h)
        · rfl)
      (by dsimp only [G]; split_ifs with h; exact absurd hz (not_lt.mpr h); rfl)
  have hG_cons_upper_zero : ∀ x₁ x₂ y₂ : ℝ, uIcc x₁ x₂ ⊆ Set.Ioo a b → 0 < y₂ →
      rectBoundary G x₁ x₂ 0 y₂ = 0 := by
    intro x₁ x₂ y₂ hx_sub hy₂
    have hrect_sub : uIcc x₁ x₂ ×ℂ uIcc 0 y₂ ⊆ U := fun p hp => Or.inr (hx_sub hp.1)
    have hcont_rect : ContinuousOn G (uIcc x₁ x₂ ×ℂ uIcc 0 y₂) := hG_cont.mono hrect_sub
    have hrb_zero : ∀ ε ∈ Set.Ioo 0 y₂, rectBoundary G x₁ x₂ ε y₂ = 0 := by
      intro ε hε
      have hsub_pos : Rectangle (x₁ + ε * I) (x₂ + y₂ * I) ⊆ {z : ℂ | 0 < z.im} := by
        intro p hp
        have him : p.im ∈ uIcc ε y₂ := by simpa [Rectangle, mem_reProdIm] using hp.2
        rw [uIcc_of_le hε.2.le] at him
        exact lt_of_lt_of_le hε.1 him.1
      have hcons := hG_diff_pos.isConservativeOn (x₁ + ε * I) (x₂ + y₂ * I) hsub_pos
      have hadd : wedgeIntegral (x₁ + ε * I) (x₂ + y₂ * I) G +
          wedgeIntegral (x₂ + y₂ * I) (x₁ + ε * I) G = 0 := by
        rw [hcons, neg_add_cancel]
      have hrect_cont : ContinuousOn G (Rectangle (x₁ + ε * I) (x₂ + y₂ * I)) :=
        hG_diff_pos.continuousOn.mono hsub_pos
      simpa [wedgeIntegral_add_eq_rectBoundary hrect_cont] using hadd
    have htend : Tendsto (fun ε : ℝ => rectBoundary G x₁ x₂ ε y₂) (𝓝[>] 0)
        (𝓝 (rectBoundary G x₁ x₂ 0 y₂)) := by
      have hcomp_rect : IsCompact (uIcc x₁ x₂ ×ℂ uIcc 0 y₂) :=
        isCompact_uIcc.reProdIm isCompact_uIcc
      obtain ⟨M, hM⟩ := hcomp_rect.exists_bound_of_continuousOn hcont_rect
      have h_horiz : Tendsto (fun ε : ℝ => ∫ x in x₁..x₂, G (x + ε * I) - G (x + y₂ * I))
          (𝓝[>] 0) (𝓝 (∫ x in x₁..x₂, G (x + (0 : ℝ) * I) - G (x + y₂ * I))) := by
        refine intervalIntegral.tendsto_integral_filter_of_dominated_convergence
          (fun _ => 2 * M) ?_ ?_ ?_ ?_
        · filter_upwards [Ioo_mem_nhdsGT hy₂] with ε hε
          have hsub : Set.MapsTo (fun x : ℝ => (x : ℂ) + ε * I) (uIcc x₁ x₂)
              (uIcc x₁ x₂ ×ℂ uIcc 0 y₂) := fun x hx => by
            simpa [mem_reProdIm, uIcc_of_le hy₂.le] using And.intro hx ⟨hε.1.le, hε.2.le⟩
          have hsub2 : Set.MapsTo (fun x : ℝ => (x : ℂ) + y₂ * I) (uIcc x₁ x₂)
              (uIcc x₁ x₂ ×ℂ uIcc 0 y₂) := fun x hx => by
            simpa [mem_reProdIm] using And.intro hx (right_mem_uIcc (a := (0 : ℝ)) (b := y₂))
          exact (((hcont_rect.comp (by fun_prop) hsub).sub
            (hcont_rect.comp (by fun_prop) hsub2)).mono uIoc_subset_uIcc).aestronglyMeasurable
            measurableSet_uIoc
        · filter_upwards [Ioo_mem_nhdsGT hy₂] with ε hε
          filter_upwards with x hx
          have hx' : x ∈ uIcc x₁ x₂ := uIoc_subset_uIcc hx
          have h1 : ‖G (x + ε * I)‖ ≤ M := hM _ (by
            simpa [mem_reProdIm, uIcc_of_le hy₂.le] using And.intro hx' ⟨hε.1.le, hε.2.le⟩)
          have h2 : ‖G (x + y₂ * I)‖ ≤ M := hM _ (by
            simpa [mem_reProdIm] using And.intro hx' (right_mem_uIcc (a := (0 : ℝ)) (b := y₂)))
          calc ‖G (x + ε * I) - G (x + y₂ * I)‖ ≤ ‖G (x + ε * I)‖ + ‖G (x + y₂ * I)‖ := norm_sub_le _ _
            _ ≤ M + M := add_le_add h1 h2
            _ = 2 * M := by ring
        · exact intervalIntegrable_const
        · filter_upwards with x hx
          have hx' : x ∈ uIcc x₁ x₂ := uIoc_subset_uIcc hx
          have hpt : ContinuousWithinAt (fun ε : ℝ => G (x + ε * I) - G (x + y₂ * I)) (Icc 0 y₂) 0 := by
            refine ((hcont_rect.comp (by fun_prop) fun ε hε => ?_).continuousWithinAt
              (show (0 : ℝ) ∈ Icc 0 y₂ from ⟨le_rfl, hy₂.le⟩)).sub continuousWithinAt_const
            simpa [mem_reProdIm, uIcc_of_le hy₂.le] using And.intro hx' hε
          rw [← nhdsWithin_Ioo_eq_nhdsGT hy₂]
          exact hpt.tendsto.mono_left (nhdsWithin_mono 0 Ioo_subset_Icc_self)
      have h_vert : Tendsto (fun ε : ℝ => ∫ y in ε..y₂, G (x₂ + y * I) - G (x₁ + y * I))
          (𝓝[>] 0) (𝓝 (∫ y in (0 : ℝ)..y₂, G (x₂ + y * I) - G (x₁ + y * I))) := by
        have hv_cont : ContinuousOn (fun y : ℝ => G (x₂ + y * I) - G (x₁ + y * I)) (uIcc y₂ 0) := by
          rw [uIcc_comm]
          exact (hcont_rect.comp (by fun_prop) fun y hy => ⟨by simp [right_mem_uIcc], by simp [hy]⟩).sub
            (hcont_rect.comp (by fun_prop) fun y hy => ⟨by simp [left_mem_uIcc], by simp [hy]⟩)
        have hprim := intervalIntegral.continuousOn_primitive_interval
          (hv_cont.integrableOn_uIcc (μ := volume))
        have ht := (hprim 0 (right_mem_uIcc (a := y₂) (b := (0 : ℝ)))).tendsto.neg
        simp only [← intervalIntegral.integral_symm y₂] at ht
        rw [← nhdsWithin_Ioo_eq_nhdsGT hy₂]
        exact ht.mono_left (nhdsWithin_mono 0 (Ioo_subset_Icc_self.trans (by rw [uIcc_comm, uIcc_of_le hy₂.le])))
      exact h_horiz.add (tendsto_const_nhds.mul h_vert)
    exact tendsto_nhds_unique htend (tendsto_const_nhds.congr' (by
      filter_upwards [Ioo_mem_nhdsGT hy₂] with ε hε
      exact (hrb_zero ε hε).symm))
  have hG_cons_lower_zero : ∀ x₁ x₂ y₁ : ℝ, uIcc x₁ x₂ ⊆ Set.Ioo a b → y₁ < 0 →
      rectBoundary G x₁ x₂ y₁ 0 = 0 := by
    intro x₁ x₂ y₁ hx_sub hy₁
    have hrect_sub : uIcc x₁ x₂ ×ℂ uIcc y₁ 0 ⊆ U := fun p hp => Or.inr (hx_sub hp.1)
    have hcont_rect : ContinuousOn G (uIcc x₁ x₂ ×ℂ uIcc y₁ 0) := hG_cont.mono hrect_sub
    have hrb_zero : ∀ ε ∈ Set.Ioo y₁ 0, rectBoundary G x₁ x₂ y₁ ε = 0 := by
      intro ε hε
      have hsub_neg : Rectangle (x₁ + y₁ * I) (x₂ + ε * I) ⊆ {z : ℂ | z.im < 0} := by
        intro p hp
        have him : p.im ∈ uIcc y₁ ε := by simpa [Rectangle, mem_reProdIm] using hp.2
        rw [uIcc_of_le hε.1.le] at him
        exact lt_of_le_of_lt him.2 hε.2
      have hcons := hG_diff_neg.isConservativeOn (x₁ + y₁ * I) (x₂ + ε * I) hsub_neg
      have hadd : wedgeIntegral (x₁ + y₁ * I) (x₂ + ε * I) G +
          wedgeIntegral (x₂ + ε * I) (x₁ + y₁ * I) G = 0 := by
        rw [hcons, neg_add_cancel]
      have hrect_cont : ContinuousOn G (Rectangle (x₁ + y₁ * I) (x₂ + ε * I)) :=
        hG_diff_neg.continuousOn.mono hsub_neg
      simpa [wedgeIntegral_add_eq_rectBoundary hrect_cont] using hadd
    have htend : Tendsto (fun ε : ℝ => rectBoundary G x₁ x₂ y₁ ε) (𝓝[<] 0)
        (𝓝 (rectBoundary G x₁ x₂ y₁ 0)) := by
      have hcomp_rect : IsCompact (uIcc x₁ x₂ ×ℂ uIcc y₁ 0) :=
        isCompact_uIcc.reProdIm isCompact_uIcc
      obtain ⟨M, hM⟩ := hcomp_rect.exists_bound_of_continuousOn hcont_rect
      have h_horiz : Tendsto (fun ε : ℝ => ∫ x in x₁..x₂, G (x + y₁ * I) - G (x + ε * I))
          (𝓝[<] 0) (𝓝 (∫ x in x₁..x₂, G (x + y₁ * I) - G (x + (0 : ℝ) * I))) := by
        refine intervalIntegral.tendsto_integral_filter_of_dominated_convergence
          (fun _ => 2 * M) ?_ ?_ ?_ ?_
        · filter_upwards [Ioo_mem_nhdsLT hy₁] with ε hε
          have hsub : Set.MapsTo (fun x : ℝ => (x : ℂ) + ε * I) (uIcc x₁ x₂)
              (uIcc x₁ x₂ ×ℂ uIcc y₁ 0) := fun x hx => by
            simpa [mem_reProdIm, uIcc_of_le hy₁.le] using And.intro hx ⟨hε.1.le, hε.2.le⟩
          have hsub1 : Set.MapsTo (fun x : ℝ => (x : ℂ) + y₁ * I) (uIcc x₁ x₂)
              (uIcc x₁ x₂ ×ℂ uIcc y₁ 0) := fun x hx => by
            simpa [mem_reProdIm] using And.intro hx (left_mem_uIcc (a := y₁) (b := (0 : ℝ)))
          exact (((hcont_rect.comp (by fun_prop) hsub1).sub
            (hcont_rect.comp (by fun_prop) hsub)).mono uIoc_subset_uIcc).aestronglyMeasurable
            measurableSet_uIoc
        · filter_upwards [Ioo_mem_nhdsLT hy₁] with ε hε
          filter_upwards with x hx
          have hx' : x ∈ uIcc x₁ x₂ := uIoc_subset_uIcc hx
          have h1 : ‖G (x + y₁ * I)‖ ≤ M := hM _ (by
            simpa [mem_reProdIm] using And.intro hx' (left_mem_uIcc (a := y₁) (b := (0 : ℝ))))
          have h2 : ‖G (x + ε * I)‖ ≤ M := hM _ (by
            simpa [mem_reProdIm, uIcc_of_le hy₁.le] using And.intro hx' ⟨hε.1.le, hε.2.le⟩)
          calc ‖G (x + y₁ * I) - G (x + ε * I)‖ ≤ ‖G (x + y₁ * I)‖ + ‖G (x + ε * I)‖ := norm_sub_le _ _
            _ ≤ M + M := add_le_add h1 h2
            _ = 2 * M := by ring
        · exact intervalIntegrable_const
        · filter_upwards with x hx
          have hx' : x ∈ uIcc x₁ x₂ := uIoc_subset_uIcc hx
          have hpt : ContinuousWithinAt (fun ε : ℝ => G (x + y₁ * I) - G (x + ε * I)) (Icc y₁ 0) 0 := by
            refine continuousWithinAt_const.sub
              ((hcont_rect.comp (by fun_prop) fun ε hε => ?_).continuousWithinAt
                (show (0 : ℝ) ∈ Icc y₁ 0 from ⟨hy₁.le, le_rfl⟩))
            simpa [mem_reProdIm, uIcc_of_le hy₁.le] using And.intro hx' hε
          rw [← nhdsWithin_Ioo_eq_nhdsLT hy₁]
          exact hpt.tendsto.mono_left (nhdsWithin_mono 0 Ioo_subset_Icc_self)
      have h_vert : Tendsto (fun ε : ℝ => ∫ y in y₁..ε, G (x₂ + y * I) - G (x₁ + y * I))
          (𝓝[<] 0) (𝓝 (∫ y in y₁..(0 : ℝ), G (x₂ + y * I) - G (x₁ + y * I))) := by
        have hv_cont : ContinuousOn (fun y : ℝ => G (x₂ + y * I) - G (x₁ + y * I)) (uIcc y₁ 0) :=
          (hcont_rect.comp (by fun_prop) fun y hy => ⟨by simp [right_mem_uIcc], by simp [hy]⟩).sub
            (hcont_rect.comp (by fun_prop) fun y hy => ⟨by simp [left_mem_uIcc], by simp [hy]⟩)
        have hprim := intervalIntegral.continuousOn_primitive_interval
          (hv_cont.integrableOn_uIcc (μ := volume))
        rw [← nhdsWithin_Ioo_eq_nhdsLT hy₁]
        exact (hprim 0 (right_mem_uIcc (a := y₁) (b := (0 : ℝ)))).tendsto.mono_left
          (nhdsWithin_mono 0 (Ioo_subset_Icc_self.trans (by rw [uIcc_of_le hy₁.le])))
      exact h_horiz.add (tendsto_const_nhds.mul h_vert)
    exact tendsto_nhds_unique htend (tendsto_const_nhds.congr' (by
      filter_upwards [Ioo_mem_nhdsLT hy₁] with ε hε
      exact (hrb_zero ε hε).symm))
  have hG_cons : IsConservativeOn G U := by
    intro z w hzw
    rw [← add_eq_zero_iff_eq_neg, wedgeIntegral_add_eq_rectBoundary (hG_cont.mono hzw)]
    by_cases hpos : (0 < z.im ∧ 0 < w.im)
    · have hsub : Rectangle z w ⊆ {p : ℂ | 0 < p.im} := by
        intro p hp
        have him : p.im ∈ uIcc z.im w.im := by simpa [Rectangle, mem_reProdIm] using hp.2
        rcases le_total z.im w.im with h | h
        · rw [uIcc_of_le h] at him; exact lt_of_lt_of_le hpos.1 him.1
        · rw [uIcc_of_ge h] at him; exact lt_of_lt_of_le hpos.2 him.1
      have hcons := hG_diff_pos.isConservativeOn z w hsub
      rw [← wedgeIntegral_add_eq_rectBoundary (hG_cont.mono hzw), hcons, neg_add_cancel]
    · by_cases hneg : (z.im < 0 ∧ w.im < 0)
      · have hsub : Rectangle z w ⊆ {p : ℂ | p.im < 0} := by
          intro p hp
          have him : p.im ∈ uIcc z.im w.im := by simpa [Rectangle, mem_reProdIm] using hp.2
          rcases le_total z.im w.im with h | h
          · rw [uIcc_of_le h] at him; exact lt_of_le_of_lt him.2 hneg.2
          · rw [uIcc_of_ge h] at him; exact lt_of_le_of_lt him.2 hneg.1
        have hcons := hG_diff_neg.isConservativeOn z w hsub
        rw [← wedgeIntegral_add_eq_rectBoundary (hG_cont.mono hzw), hcons, neg_add_cancel]
      · have h0_mem : (0 : ℝ) ∈ uIcc z.im w.im := by
          rcases le_total z.im 0 with hz0 | hz0 <;> rcases le_total w.im 0 with hw0 | hw0
          · rcases eq_or_lt_of_le hz0 with hz0' | hz0' <;>
              rcases eq_or_lt_of_le hw0 with hw0' | hw0'
            · simp [hz0', hw0']
            · rw [hz0']; exact left_mem_uIcc
            · rw [hw0']; exact right_mem_uIcc
            · exact absurd ⟨hz0', hw0'⟩ hneg
          · rw [uIcc_of_le (hz0.trans hw0)]; exact ⟨hz0, hw0⟩
          · rw [uIcc_of_ge (hw0.trans hz0)]; exact ⟨hw0, hz0⟩
          · rcases eq_or_lt_of_le hz0 with hz0' | hz0' <;>
              rcases eq_or_lt_of_le hw0 with hw0' | hw0'
            · simp [← hz0']
            · rw [← hz0']; exact left_mem_uIcc
            · rw [← hw0']; exact right_mem_uIcc
            · exact absurd ⟨hz0', hw0'⟩ hpos
        have hx_sub : uIcc z.re w.re ⊆ Set.Ioo a b := by
          intro x hx
          have hmem : (x : ℂ) ∈ Rectangle z w := by
            simpa [Rectangle, mem_reProdIm] using And.intro hx h0_mem
          rcases hzw hmem with (h | h) | h
          · simp at h
          · simp at h
          · exact h
        have hunion : uIcc z.im 0 ∪ uIcc 0 w.im = uIcc z.im w.im := by
          ext y
          simp only [mem_union, mem_uIcc]
          rcases mem_uIcc.mp h0_mem with ⟨h1, h2⟩ | ⟨h1, h2⟩
          · constructor
            · rintro (⟨h, h'⟩ | ⟨h, h'⟩) <;> exact Or.inl ⟨by linarith, by linarith⟩
            · rintro (⟨h, h'⟩ | ⟨h, h'⟩)
              · rcases le_total y 0 with hy0 | hy0
                · exact Or.inl (Or.inl ⟨h, hy0⟩)
                · exact Or.inr (Or.inl ⟨hy0, h'⟩)
              · exact Or.inl (Or.inl ⟨by linarith, by linarith⟩)
          · constructor
            · rintro (⟨h, h'⟩ | ⟨h, h'⟩) <;> exact Or.inr ⟨by linarith, by linarith⟩
            · rintro (⟨h, h'⟩ | ⟨h, h'⟩)
              · exact Or.inr (Or.inr ⟨by linarith, by linarith⟩)
              · rcases le_total y 0 with hy0 | hy0
                · exact Or.inr (Or.inr ⟨h, hy0⟩)
                · exact Or.inl (Or.inr ⟨hy0, h'⟩)
        have hcont_split : ContinuousOn G (uIcc z.re w.re ×ℂ (uIcc z.im 0 ∪ uIcc 0 w.im)) := by
          refine hG_cont.mono fun p hp => ?_
          have hp' : p ∈ Rectangle z w := by
            refine ⟨hp.1, ?_⟩
            rw [← hunion]
            exact hp.2
          exact hzw hp'
        rw [rectBoundary_split_y hcont_split]
        have hpart1 : rectBoundary G z.re w.re z.im 0 = 0 := by
          rcases lt_trichotomy z.im 0 with h | h | h
          · exact hG_cons_lower_zero z.re w.re z.im hx_sub h
          · rw [h]; simp [rectBoundary]
          · rw [rectBoundary_swap_y, hG_cons_upper_zero z.re w.re z.im hx_sub h, neg_zero]
        have hpart2 : rectBoundary G z.re w.re 0 w.im = 0 := by
          rcases lt_trichotomy w.im 0 with h | h | h
          · rw [rectBoundary_swap_y, hG_cons_lower_zero z.re w.re w.im hx_sub h, neg_zero]
          · rw [h]; simp [rectBoundary]
          · exact hG_cons_upper_zero z.re w.re w.im hx_sub h
        rw [hpart1, hpart2, add_zero]
  have hG_diff : DifferentiableOn ℂ G U :=
    (isConservativeOn_and_continuousOn_iff_isDifferentiableOn hU_open).mp ⟨hG_cons, hG_cont⟩
  have hG_ana : AnalyticOnNhd ℂ G U := hG_diff.analyticOnNhd hU_open
  let z₀ : ℂ := ((a + b) / 2 : ℝ)
  have hz₀ : z₀ ∈ U := by
    right; simp [z₀]; constructor <;> linarith
  have hfreq : ∃ᶠ z in 𝓝[≠] z₀, G z = 0 := by
    rw [frequently_nhdsWithin_iff, Metric.nhds_basis_ball.frequently_iff]
    intro ε hε
    let δ : ℝ := min ((b - a) / 4) (ε / 2)
    have hδ_pos : 0 < δ := lt_min (by linarith) (by linarith)
    refine ⟨((a + b) / 2 + δ : ℝ), ?_, ?_, ?_⟩
    · rw [Metric.mem_ball, dist_eq_norm]
      have hsub : ((((a + b) / 2 + δ : ℝ) : ℂ) - z₀) = (δ : ℂ) := by
        dsimp [z₀]; push_cast; ring
      rw [hsub, Complex.norm_real, Real.norm_of_nonneg hδ_pos.le]
      exact lt_of_le_of_lt (min_le_right _ _) (by linarith)
    · rw [hG_eq_pos _ (by simp)]
      apply hzero
      have hle : δ ≤ (b - a) / 4 := min_le_left _ _
      constructor <;> linarith
    · intro h
      have hre := congrArg Complex.re h
      simp [z₀] at hre
      linarith
  have hG_zero : EqOn G 0 U :=
    hG_ana.eqOn_zero_of_preconnected_of_frequently_eq_zero hU_preconn hz₀ hfreq
  intro z hz
  rcases eq_or_lt_of_le hz with hz0 | hz_pos
  · have hlim : Tendsto (fun ε : ℝ => F (z + (ε : ℂ) * I)) (𝓝[>] 0) (𝓝 (F z)) := by
      have hc : ContinuousWithinAt (fun ε : ℝ => F (z + (ε : ℂ) * I)) (Ici 0) 0 := by
        refine (hcont.comp (by fun_prop) fun ε (hε : 0 ≤ ε) => ?_).continuousWithinAt
          (mem_Ici.mpr (le_refl 0))
        simp [← hz0, hε]
      simpa using hc.tendsto.mono_left (nhdsWithin_mono 0 Ioi_subset_Ici_self)
    have hzero_eps : ∀ ε ∈ Set.Ioi (0 : ℝ), F (z + (ε : ℂ) * I) = 0 := by
      intro ε (hε : 0 < ε)
      have hmem : z + (ε : ℂ) * I ∈ U := Or.inl (Or.inl (by simp [← hz0, hε]))
      rw [← hG_eq_pos _ (by simp [← hz0, hε.le])]
      exact hG_zero hmem
    exact tendsto_nhds_unique hlim (tendsto_const_nhds.congr' (by
      filter_upwards [self_mem_nhdsWithin] with ε hε
      exact (hzero_eps ε hε).symm))
  · rw [← hG_eq_pos z hz]
    exact hG_zero (Or.inl (Or.inl hz_pos))

private noncomputable def laplaceFourier (ν : Measure ℝ) (z : ℂ) : ℂ :=
  ∫ lam : ℝ, Complex.exp (Complex.I * z * (lam : ℂ)) ∂ν

private lemma exp_upperHalfPlane_norm_le {z : ℂ} {lam : ℝ} (hz : 0 ≤ z.im) (hlam : 0 ≤ lam) :
    ‖Complex.exp (Complex.I * z * (lam : ℂ))‖ ≤ 1 := by
  rw [Complex.norm_exp]
  have hre : (Complex.I * z * (lam : ℂ)).re = -z.im * lam := by
    simp [Complex.mul_re, Complex.I_re, Complex.I_im]
  rw [hre]
  exact Real.exp_le_one_iff.mpr (mul_nonpos_of_nonpos_of_nonneg (neg_nonpos.mpr hz) hlam)

private lemma mul_exp_neg_le_inv {δ lam : ℝ} (hδ : 0 < δ) (_hlam : 0 ≤ lam) :
    lam * Real.exp (-δ * lam) ≤ δ⁻¹ := by
  have hle : δ * lam ≤ Real.exp (δ * lam) := by
    linarith [Real.add_one_le_exp (δ * lam)]
  have hexp_pos : 0 < Real.exp (δ * lam) := Real.exp_pos _
  have hneg : -δ * lam = -(δ * lam) := by ring
  rw [hneg, Real.exp_neg, ← div_eq_mul_inv, div_le_iff₀ hexp_pos]
  calc lam = δ⁻¹ * (δ * lam) := by field_simp [hδ.ne']
    _ ≤ δ⁻¹ * Real.exp (δ * lam) := mul_le_mul_of_nonneg_left hle (inv_nonneg.mpr hδ.le)

private lemma ae_nonneg_of_measure_Iio {ν : Measure ℝ} (hsupp : ν (Set.Iio 0) = 0) :
    ∀ᵐ lam ∂ν, 0 ≤ lam := by
  rw [ae_iff]
  have hset : {lam : ℝ | ¬ 0 ≤ lam} = Set.Iio 0 := by ext lam; simp
  rw [hset]
  exact hsupp

private lemma laplaceFourier_continuousOn (ν : Measure ℝ) [IsFiniteMeasure ν]
    (hsupp : ν (Set.Iio 0) = 0) :
    ContinuousOn (laplaceFourier ν) {z : ℂ | 0 ≤ z.im} := by
  have hae : ∀ᵐ lam ∂ν, 0 ≤ lam := ae_nonneg_of_measure_Iio hsupp
  intro z₀ _
  let F : ℂ → ℝ → ℂ := fun z lam => Complex.exp (Complex.I * z * (lam : ℂ))
  change ContinuousWithinAt (fun z => ∫ lam : ℝ, F z lam ∂ν) {z : ℂ | 0 ≤ z.im} z₀
  refine MeasureTheory.continuousWithinAt_of_dominated
    (F := F) (bound := fun _ => (1 : ℝ)) ?_ ?_ (integrable_const 1) ?_
  · filter_upwards with z
    exact (by fun_prop : Continuous (F z)).aestronglyMeasurable
  · filter_upwards [self_mem_nhdsWithin] with z (hz : 0 ≤ z.im)
    filter_upwards [hae] with lam hlam
    exact exp_upperHalfPlane_norm_le hz hlam
  · filter_upwards with lam
    exact (by fun_prop : Continuous (fun z : ℂ => F z lam)).continuousWithinAt

private lemma laplaceFourier_differentiableOn (ν : Measure ℝ) [IsFiniteMeasure ν]
    (hsupp : ν (Set.Iio 0) = 0) :
    DifferentiableOn ℂ (laplaceFourier ν) {z : ℂ | 0 < z.im} := by
  have hae : ∀ᵐ lam ∂ν, 0 ≤ lam := ae_nonneg_of_measure_Iio hsupp
  intro z₀ hz₀
  change 0 < z₀.im at hz₀
  let δ : ℝ := z₀.im / 2
  have hδ : 0 < δ := half_pos hz₀
  have hball_im : ∀ w ∈ Metric.ball z₀ δ, δ ≤ w.im := by
    intro w hw
    have hd : |w.im - z₀.im| < δ := by
      have h1 : |w.im - z₀.im| ≤ ‖w - z₀‖ := by
        simpa [Complex.sub_im] using Complex.abs_im_le_norm (w - z₀)
      have h2 : ‖w - z₀‖ < δ := by rwa [← dist_eq_norm]
      exact lt_of_le_of_lt h1 h2
    dsimp only [δ] at hd ⊢
    linarith [(abs_lt.mp hd).1]
  let F : ℂ → ℝ → ℂ := fun z lam => Complex.exp (Complex.I * z * (lam : ℂ))
  let F' : ℂ → ℝ → ℂ := fun z lam => Complex.I * (lam : ℂ) * Complex.exp (Complex.I * z * (lam : ℂ))
  have hd := hasDerivAt_integral_of_dominated_loc_of_deriv_le (μ := ν) (F := F) (F' := F')
    (x₀ := z₀) (bound := fun _ => δ⁻¹) (s := Metric.ball z₀ δ)
    (Metric.ball_mem_nhds z₀ hδ) ?_ ?_ ?_ ?_ ?_ ?_
  · exact hd.2.differentiableAt.differentiableWithinAt
  · filter_upwards with z
    exact (by fun_prop : Continuous (F z)).aestronglyMeasurable
  · refine Integrable.of_bound (by fun_prop : Continuous (F z₀)).aestronglyMeasurable 1 ?_
    filter_upwards [hae] with lam hlam
    exact exp_upperHalfPlane_norm_le hz₀.le hlam
  · exact (by fun_prop : Continuous (F' z₀)).aestronglyMeasurable
  · filter_upwards [hae] with lam hlam w hw
    dsimp only [F']
    rw [norm_mul, norm_mul, Complex.norm_I, one_mul, Complex.norm_real,
      Real.norm_of_nonneg hlam, Complex.norm_exp]
    have hre : (Complex.I * w * (lam : ℂ)).re = -w.im * lam := by
      simp [Complex.mul_re, Complex.I_re, Complex.I_im]
    rw [hre]
    calc lam * Real.exp (-w.im * lam)
        ≤ lam * Real.exp (-δ * lam) := by
          gcongr
          exact hball_im w hw
      _ ≤ δ⁻¹ := mul_exp_neg_le_inv hδ hlam
  · exact integrable_const δ⁻¹
  · filter_upwards with lam w _
    dsimp only [F, F']
    have hlin : HasDerivAt (fun z : ℂ => Complex.I * z * (lam : ℂ)) (Complex.I * (lam : ℂ)) w := by
      have h1 : HasDerivAt (fun z : ℂ => z) 1 w := hasDerivAt_id w
      simpa [mul_assoc] using (h1.const_mul Complex.I).mul_const (lam : ℂ)
    simpa [mul_comm, mul_assoc, mul_left_comm] using hlin.cexp

/-- **Reeh–Schlieder Spectral Analyticity on an Open Time Interval:**
For any finite Borel measure `ν` on `ℝ` supported on `[0, ∞)` (`ν (Iio 0) = 0`), if
`∫ λ, exp (-i t λ) dν = 0` for all `t ∈ (a, b)` (`a < b`), then it vanishes for all `t : ℝ`. -/
theorem reeh_schlieder_spectral_interval (ν : Measure ℝ) [IsFiniteMeasure ν]
    (hsupp : ν (Set.Iio 0) = 0) {a b : ℝ} (hab : a < b)
    (hzero : ∀ t ∈ Set.Ioo a b,
      ∫ lam : ℝ, Complex.exp (-Complex.I * (t : ℂ) * (lam : ℂ)) ∂ν = 0) :
    ∀ t : ℝ, ∫ lam : ℝ, Complex.exp (-Complex.I * (t : ℂ) * (lam : ℂ)) ∂ν = 0 := by
  have hvanish : ∀ z : ℂ, 0 ≤ z.im → laplaceFourier ν z = 0 := by
    refine holomorphic_upperHalfPlane_zero_on_interval (a := -b) (b := -a) (by linarith)
      (laplaceFourier_differentiableOn ν hsupp) (laplaceFourier_continuousOn ν hsupp) ?_
    intro s hs
    have hneg : -s ∈ Set.Ioo a b := ⟨by linarith [hs.2], by linarith [hs.1]⟩
    have h := hzero (-s) hneg
    simpa [laplaceFourier, neg_mul, mul_neg, Complex.ofReal_neg] using h
  intro t
  have h := hvanish (-t : ℝ) (by simp)
  simpa [laplaceFourier, neg_mul, mul_neg, Complex.ofReal_neg] using h

set_option maxHeartbeats 400000 in
private lemma fockTranslation_neg_time_eq_fockUnitary {d : ℕ} (m t : ℝ) :
    (DotProduct.fockTranslation d m (-t, 0)).toLinearIsometry.toContinuousLinearMap =
      DotProduct.fockUnitary (volume : Measure (EuclideanSpace ℝ (Fin d)))
        (DotProduct.modeDispersion m) (DotProduct.modeDispersion_measurable m) t := by
  let vol : Measure (EuclideanSpace ℝ (Fin d)) := volume
  apply ContinuousLinearMap.ext_on
    (Submodule.dense_iff_topologicalClosure_eq_top.mpr (DotProduct.coherentVec_dense vol))
  rintro _ ⟨u, rfl⟩
  change DotProduct.secondQuantize vol (DotProduct.translationUnitary d m (-t, 0))
      (DotProduct.coherentVec vol u) =
    DotProduct.fockUnitary vol (DotProduct.modeDispersion m)
      (DotProduct.modeDispersion_measurable m) t (DotProduct.coherentVec vol u)
  rw [DotProduct.secondQuantize_coherent, DotProduct.fockUnitary_coherent]
  congr 1
  apply Lp.ext
  filter_upwards [DotProduct.translationUnitary_apply_ae d m (-t, 0) u,
    DotProduct.FeatureDensity.complexMultiplier_apply_ae
      (DotProduct.MomentumFock.unitaryWeight (DotProduct.modeDispersion m) t)
      (DotProduct.MomentumFock.unitaryWeight_memLp vol _
        (DotProduct.modeDispersion_measurable m) t) u] with k hk hk'
  exact hk.trans (Eq.trans (by
    simp only [inner_zero_left, sub_zero, DotProduct.MomentumFock.unitaryWeight,
      neg_mul, Complex.ofReal_neg, Complex.ofReal_mul, mul_comm Complex.I]) hk'.symm)

set_option maxHeartbeats 1200000 in
/-- Matrix coefficient identity connecting `DotProduct.fockUnitary` to
`DotProduct.Extension.fockTranslationMeasure`. -/
theorem fockUnitary_inner_eq_fockTranslationMeasure {d : ℕ} (m t : ℝ)
    (ψ : DotProduct.momentumFock (volume : Measure (EuclideanSpace ℝ (Fin d)))) :
    inner ℂ ψ (DotProduct.fockUnitary (volume : Measure (EuclideanSpace ℝ (Fin d)))
      (DotProduct.modeDispersion m) (DotProduct.modeDispersion_measurable m) t ψ) =
      ∫ p, Complex.exp (-Complex.I * (t : ℂ) * (p.1 : ℂ))
        ∂DotProduct.Extension.fockTranslationMeasure m ψ := by
  let vol : Measure (EuclideanSpace ℝ (Fin d)) := volume
  have hU := congrArg (fun T : DotProduct.momentumFock vol →L[ℂ] DotProduct.momentumFock vol => T ψ)
    (fockTranslation_neg_time_eq_fockUnitary (d := d) m t)
  rw [← hU]
  change inner ℂ ψ ((DotProduct.fockTranslation d m (-t, 0)) ψ) = _
  rw [DotProduct.Extension.fockTranslationMeasure_coefficient m (-t, 0) ψ]
  congr 1; ext p
  simp only [inner_zero_left, sub_zero, neg_mul, Complex.ofReal_neg, Complex.ofReal_mul]
  ring_nf

section GeneralFockReehSchlieder

private noncomputable def fockSectorSpectral {X : Type*} [MeasurableSpace X]
    (μ : Measure X) [SigmaFinite μ] (ω : X → ℝ)
    (φ v : DotProduct.momentumFock μ) (n : ℕ) (z : ℂ) : ℂ :=
  ∫ k : Fin n → X, Complex.exp (Complex.I * z * ((∑ i, ω (k i) : ℝ) : ℂ)) *
    (star ((φ n).1 k) * (v n).1 k) ∂(DotProduct.MomentumFock.powerMeasure μ n)

private lemma sector_prod_norm_integrable {X : Type*} [MeasurableSpace X]
    (μ : Measure X) [SigmaFinite μ] (φ v : DotProduct.momentumFock μ) (n : ℕ) :
    Integrable (fun k : Fin n → X => ‖star ((φ n).1 k) * (v n).1 k‖)
      (DotProduct.MomentumFock.powerMeasure μ n) := by
  have h1 : Integrable (fun k => ‖(φ n).1 k‖ ^ 2) (DotProduct.MomentumFock.powerMeasure μ n) :=
    (Lp.memLp (φ n).1).integrable_norm_pow (by norm_num)
  have h2 : Integrable (fun k => ‖(v n).1 k‖ ^ 2) (DotProduct.MomentumFock.powerMeasure μ n) :=
    (Lp.memLp (v n).1).integrable_norm_pow (by norm_num)
  have hmaj : Integrable (fun k => (‖(φ n).1 k‖ ^ 2 + ‖(v n).1 k‖ ^ 2) / 2)
      (DotProduct.MomentumFock.powerMeasure μ n) := (h1.add h2).div_const 2
  have hm : AEStronglyMeasurable (fun k : Fin n → X => ‖star ((φ n).1 k) * (v n).1 k‖)
      (DotProduct.MomentumFock.powerMeasure μ n) :=
    ((Lp.aestronglyMeasurable (φ n).1).star.mul (Lp.aestronglyMeasurable (v n).1)).norm
  refine hmaj.mono' hm (ae_of_all _ fun k => ?_)
  rw [norm_norm, norm_mul, norm_star]
  nlinarith [sq_nonneg (‖(φ n).1 k‖ - ‖(v n).1 k‖)]

private lemma sector_prod_norm_integral_le {X : Type*} [MeasurableSpace X]
    (μ : Measure X) [SigmaFinite μ] (φ v : DotProduct.momentumFock μ) (n : ℕ) :
    ∫ k : Fin n → X, ‖star ((φ n).1 k) * (v n).1 k‖ ∂(DotProduct.MomentumFock.powerMeasure μ n) ≤
      (‖φ n‖ ^ 2 + ‖v n‖ ^ 2) / 2 := by
  have h1 : Integrable (fun k => ‖(φ n).1 k‖ ^ 2) (DotProduct.MomentumFock.powerMeasure μ n) :=
    (Lp.memLp (φ n).1).integrable_norm_pow (by norm_num)
  have h2 : Integrable (fun k => ‖(v n).1 k‖ ^ 2) (DotProduct.MomentumFock.powerMeasure μ n) :=
    (Lp.memLp (v n).1).integrable_norm_pow (by norm_num)
  have hmaj : Integrable (fun k => (‖(φ n).1 k‖ ^ 2 + ‖(v n).1 k‖ ^ 2) / 2)
      (DotProduct.MomentumFock.powerMeasure μ n) := (h1.add h2).div_const 2
  calc ∫ k, ‖star ((φ n).1 k) * (v n).1 k‖ ∂(DotProduct.MomentumFock.powerMeasure μ n)
      ≤ ∫ k, (‖(φ n).1 k‖ ^ 2 + ‖(v n).1 k‖ ^ 2) / 2 ∂(DotProduct.MomentumFock.powerMeasure μ n) := by
        refine integral_mono (sector_prod_norm_integrable μ φ v n) hmaj fun k => ?_
        rw [norm_mul, norm_star]
        nlinarith [sq_nonneg (‖(φ n).1 k‖ - ‖(v n).1 k‖)]
    _ = ((∫ k, ‖(φ n).1 k‖ ^ 2 ∂(DotProduct.MomentumFock.powerMeasure μ n)) +
          (∫ k, ‖(v n).1 k‖ ^ 2 ∂(DotProduct.MomentumFock.powerMeasure μ n))) / 2 := by
        rw [integral_div, integral_add h1 h2]
    _ = (‖φ n‖ ^ 2 + ‖v n‖ ^ 2) / 2 := by
        rw [← DotProduct.FeatureDensity.l2_norm_sq_eq_integral (φ n).1,
          ← DotProduct.FeatureDensity.l2_norm_sq_eq_integral (v n).1]
        rfl

private lemma fockSectorSpectral_norm_le {X : Type*} [MeasurableSpace X]
    (μ : Measure X) [SigmaFinite μ] (ω : X → ℝ) (hω_nn : ∀ k, 0 ≤ ω k)
    (φ v : DotProduct.momentumFock μ) (n : ℕ) {z : ℂ} (hz : 0 ≤ z.im) :
    ‖fockSectorSpectral μ ω φ v n z‖ ≤ (‖φ n‖ ^ 2 + ‖v n‖ ^ 2) / 2 := by
  calc ‖fockSectorSpectral μ ω φ v n z‖
      ≤ ∫ k, ‖Complex.exp (Complex.I * z * ((∑ i, ω (k i) : ℝ) : ℂ)) *
          (star ((φ n).1 k) * (v n).1 k)‖ ∂(DotProduct.MomentumFock.powerMeasure μ n) :=
        norm_integral_le_integral_norm _
    _ ≤ ∫ k, ‖star ((φ n).1 k) * (v n).1 k‖ ∂(DotProduct.MomentumFock.powerMeasure μ n) := by
        refine integral_mono_of_nonneg (ae_of_all _ fun _ => norm_nonneg _)
          (sector_prod_norm_integrable μ φ v n) (ae_of_all _ fun k => ?_)
        change ‖Complex.exp (Complex.I * z * ((∑ i, ω (k i) : ℝ) : ℂ)) *
            (star ((φ n).1 k) * (v n).1 k)‖ ≤ _
        rw [norm_mul]
        exact mul_le_of_le_one_left (norm_nonneg _)
          (exp_upperHalfPlane_norm_le hz (Finset.sum_nonneg fun i _ => hω_nn (k i)))
    _ ≤ (‖φ n‖ ^ 2 + ‖v n‖ ^ 2) / 2 := sector_prod_norm_integral_le μ φ v n

private lemma fockSectorSpectral_continuousOn {X : Type*} [MeasurableSpace X]
    (μ : Measure X) [SigmaFinite μ] (ω : X → ℝ) (hω : Measurable ω) (hω_nn : ∀ k, 0 ≤ ω k)
    (φ v : DotProduct.momentumFock μ) (n : ℕ) :
    ContinuousOn (fockSectorSpectral μ ω φ v n) {z : ℂ | 0 ≤ z.im} := by
  intro z₀ _
  let g : (Fin n → X) → ℂ := fun k => star ((φ n).1 k) * (v n).1 k
  have hg_ae : AEStronglyMeasurable g (DotProduct.MomentumFock.powerMeasure μ n) :=
    (Lp.aestronglyMeasurable (φ n).1).star.mul (Lp.aestronglyMeasurable (v n).1)
  have hω_meas : Measurable (fun k : Fin n → X => ∑ i : Fin n, ω (k i)) :=
    Finset.measurable_sum _ fun i _ => hω.comp (measurable_pi_apply i)
  let F : ℂ → (Fin n → X) → ℂ := fun z k =>
    Complex.exp (Complex.I * z * ((∑ i, ω (k i) : ℝ) : ℂ)) * g k
  change ContinuousWithinAt (fun z => ∫ k, F z k ∂(DotProduct.MomentumFock.powerMeasure μ n))
    {z : ℂ | 0 ≤ z.im} z₀
  refine MeasureTheory.continuousWithinAt_of_dominated
    (F := F) (bound := fun k => ‖g k‖) ?_ ?_ (sector_prod_norm_integrable μ φ v n) ?_
  · filter_upwards with z
    have hexp_meas : Measurable (fun k : Fin n → X =>
        Complex.exp (Complex.I * z * ((∑ i, ω (k i) : ℝ) : ℂ))) :=
      (Complex.continuous_exp.measurable.comp (measurable_const.mul
        (Complex.continuous_ofReal.measurable.comp hω_meas)))
    exact hexp_meas.aestronglyMeasurable.mul hg_ae
  · filter_upwards [self_mem_nhdsWithin] with z (hz : 0 ≤ z.im)
    filter_upwards with k
    dsimp only [F]
    rw [norm_mul]
    exact mul_le_of_le_one_left (norm_nonneg _)
      (exp_upperHalfPlane_norm_le hz (Finset.sum_nonneg fun i _ => hω_nn (k i)))
  · filter_upwards with k
    exact (by fun_prop : Continuous (fun z : ℂ => F z k)).continuousWithinAt

private lemma fockSectorSpectral_differentiableOn {X : Type*} [MeasurableSpace X]
    (μ : Measure X) [SigmaFinite μ] (ω : X → ℝ) (hω : Measurable ω) (hω_nn : ∀ k, 0 ≤ ω k)
    (φ v : DotProduct.momentumFock μ) (n : ℕ) :
    DifferentiableOn ℂ (fockSectorSpectral μ ω φ v n) {z : ℂ | 0 < z.im} := by
  intro z₀ hz₀
  change 0 < z₀.im at hz₀
  let δ : ℝ := z₀.im / 2
  have hδ : 0 < δ := half_pos hz₀
  have hball_im : ∀ w ∈ Metric.ball z₀ δ, δ ≤ w.im := by
    intro w hw
    have hd : |w.im - z₀.im| < δ := by
      have h1 : |w.im - z₀.im| ≤ ‖w - z₀‖ := by
        simpa [Complex.sub_im] using Complex.abs_im_le_norm (w - z₀)
      have h2 : ‖w - z₀‖ < δ := by rwa [← dist_eq_norm]
      exact lt_of_le_of_lt h1 h2
    dsimp only [δ] at hd ⊢
    linarith [(abs_lt.mp hd).1]
  let g : (Fin n → X) → ℂ := fun k => star ((φ n).1 k) * (v n).1 k
  have hg_ae : AEStronglyMeasurable g (DotProduct.MomentumFock.powerMeasure μ n) :=
    (Lp.aestronglyMeasurable (φ n).1).star.mul (Lp.aestronglyMeasurable (v n).1)
  have hω_meas : Measurable (fun k : Fin n → X => ∑ i : Fin n, ω (k i)) :=
    Finset.measurable_sum _ fun i _ => hω.comp (measurable_pi_apply i)
  let F : ℂ → (Fin n → X) → ℂ := fun z k =>
    Complex.exp (Complex.I * z * ((∑ i, ω (k i) : ℝ) : ℂ)) * g k
  let F' : ℂ → (Fin n → X) → ℂ := fun z k =>
    Complex.I * ((∑ i, ω (k i) : ℝ) : ℂ) *
      Complex.exp (Complex.I * z * ((∑ i, ω (k i) : ℝ) : ℂ)) * g k
  have hd := hasDerivAt_integral_of_dominated_loc_of_deriv_le
    (μ := DotProduct.MomentumFock.powerMeasure μ n) (F := F) (F' := F')
    (x₀ := z₀) (bound := fun k => δ⁻¹ * ‖g k‖) (s := Metric.ball z₀ δ)
    (Metric.ball_mem_nhds z₀ hδ) ?_ ?_ ?_ ?_ ?_ ?_
  · exact hd.2.differentiableAt.differentiableWithinAt
  · filter_upwards with z
    have hexp_meas : Measurable (fun k : Fin n → X =>
        Complex.exp (Complex.I * z * ((∑ i, ω (k i) : ℝ) : ℂ))) :=
      (Complex.continuous_exp.measurable.comp (measurable_const.mul
        (Complex.continuous_ofReal.measurable.comp hω_meas)))
    exact hexp_meas.aestronglyMeasurable.mul hg_ae
  · refine (sector_prod_norm_integrable μ φ v n).mono' ?_ (ae_of_all _ fun k => ?_)
    · have hexp_meas : Measurable (fun k : Fin n → X =>
          Complex.exp (Complex.I * z₀ * ((∑ i, ω (k i) : ℝ) : ℂ))) :=
        (Complex.continuous_exp.measurable.comp (measurable_const.mul
          (Complex.continuous_ofReal.measurable.comp hω_meas)))
      exact hexp_meas.aestronglyMeasurable.mul hg_ae
    · dsimp only [F]
      rw [norm_mul]
      exact mul_le_of_le_one_left (norm_nonneg _)
        (exp_upperHalfPlane_norm_le hz₀.le (Finset.sum_nonneg fun i _ => hω_nn (k i)))
  · have hmul_meas : Measurable (fun k : Fin n → X =>
        Complex.I * ((∑ i, ω (k i) : ℝ) : ℂ) *
          Complex.exp (Complex.I * z₀ * ((∑ i, ω (k i) : ℝ) : ℂ))) :=
      (measurable_const.mul (Complex.continuous_ofReal.measurable.comp hω_meas)).mul
        (Complex.continuous_exp.measurable.comp (measurable_const.mul
          (Complex.continuous_ofReal.measurable.comp hω_meas)))
    exact hmul_meas.aestronglyMeasurable.mul hg_ae
  · filter_upwards with k w hw
    dsimp only [F']
    have hsum_nn : 0 ≤ ∑ i : Fin n, ω (k i) := Finset.sum_nonneg fun i _ => hω_nn (k i)
    rw [norm_mul, norm_mul, norm_mul, Complex.norm_I, one_mul, Complex.norm_real,
      Real.norm_of_nonneg hsum_nn, Complex.norm_exp]
    have hre : (Complex.I * w * ((∑ i, ω (k i) : ℝ) : ℂ)).re = -w.im * ∑ i, ω (k i) := by
      simp [Complex.mul_re, Complex.I_re, Complex.I_im]
    rw [hre]
    refine mul_le_mul_of_nonneg_right ?_ (norm_nonneg _)
    calc (∑ i, ω (k i)) * Real.exp (-w.im * ∑ i, ω (k i))
        ≤ (∑ i, ω (k i)) * Real.exp (-δ * ∑ i, ω (k i)) := by
          gcongr
          exact hball_im w hw
      _ ≤ δ⁻¹ := mul_exp_neg_le_inv hδ hsum_nn
  · exact (sector_prod_norm_integrable μ φ v n).const_mul δ⁻¹
  · filter_upwards with k w _
    dsimp only [F, F']
    have hlin : HasDerivAt (fun z : ℂ => Complex.I * z * ((∑ i, ω (k i) : ℝ) : ℂ))
        (Complex.I * ((∑ i, ω (k i) : ℝ) : ℂ)) w := by
      simpa [mul_assoc] using ((hasDerivAt_id w).const_mul Complex.I).mul_const _
    simpa [mul_comm, mul_assoc, mul_left_comm] using (hlin.cexp.mul_const (g k))

set_option maxHeartbeats 400000 in
private lemma fockUnitary_time_interval_span {X : Type*} [MeasurableSpace X]
    (μ : Measure X) [SigmaFinite μ] (ω : X → ℝ) (hω : Measurable ω) (hω_nn : ∀ k, 0 ≤ ω k)
    {a b : ℝ} (hab : a < b) (S : Set (DotProduct.momentumFock μ)) :
    (Submodule.span ℂ {y | ∃ t ∈ Set.Ioo a b, ∃ v ∈ S,
        y = DotProduct.fockUnitary μ ω hω t v}).topologicalClosure =
      (Submodule.span ℂ {y | ∃ t : ℝ, ∃ v ∈ S,
        y = DotProduct.fockUnitary μ ω hω t v}).topologicalClosure := by
  let K₁ := (Submodule.span ℂ {y | ∃ t ∈ Set.Ioo a b, ∃ v ∈ S,
    y = DotProduct.fockUnitary μ ω hω t v}).topologicalClosure
  let K₂ := (Submodule.span ℂ {y | ∃ t : ℝ, ∃ v ∈ S,
    y = DotProduct.fockUnitary μ ω hω t v}).topologicalClosure
  apply le_antisymm
  · exact Submodule.topologicalClosure_mono (Submodule.span_mono fun y ⟨t, _, v, hv, hy⟩ =>
      ⟨t, v, hv, hy⟩)
  · change K₂ ≤ K₁
    rw [← K₁.orthogonal_orthogonal]
    intro y hy
    rw [Submodule.mem_orthogonal]
    intro φ hφ
    have hφ_ortho : ∀ t ∈ Set.Ioo a b, ∀ v ∈ S,
        inner ℂ φ (DotProduct.fockUnitary μ ω hω t v) = 0 := by
      intro t ht v hv
      have hmem : DotProduct.fockUnitary μ ω hω t v ∈ K₁ :=
        Submodule.le_topologicalClosure _ (Submodule.subset_span ⟨t, ht, v, hv, rfl⟩)
      exact inner_eq_zero_symm.mp (hφ _ hmem)
    have hφ_all : ∀ t : ℝ, ∀ v ∈ S,
        inner ℂ φ (DotProduct.fockUnitary μ ω hω t v) = 0 := by
      intro t v hv
      let F : ℂ → ℂ := fun z => ∑' n : ℕ, fockSectorSpectral μ ω φ v n z
      have hφ_sum : Summable (fun n : ℕ => ‖φ n‖ ^ 2) := by
        simpa using (lp.hasSum_norm (p := 2) (by norm_num) φ).summable
      have hv_sum : Summable (fun n : ℕ => ‖v n‖ ^ 2) := by
        simpa using (lp.hasSum_norm (p := 2) (by norm_num) v).summable
      have hu : Summable (fun n : ℕ => (‖φ n‖ ^ 2 + ‖v n‖ ^ 2) / 2) :=
        (hφ_sum.add hv_sum).div_const 2
      have hcont : ContinuousOn F {z : ℂ | 0 ≤ z.im} := by
        have htu : TendstoUniformlyOn (fun s : Finset ℕ => fun z =>
            ∑ n ∈ s, fockSectorSpectral μ ω φ v n z) F atTop {z : ℂ | 0 ≤ z.im} :=
          tendstoUniformlyOn_tsum hu fun n z hz => fockSectorSpectral_norm_le μ ω hω_nn φ v n hz
        refine htu.continuousOn (Eventually.of_forall fun s => ?_).frequently
        exact continuousOn_finsetSum s fun n _ => fockSectorSpectral_continuousOn μ ω hω hω_nn φ v n
      have hdiff : DifferentiableOn ℂ F {z : ℂ | 0 < z.im} :=
        differentiableOn_tsum_of_summable_norm hu
          (fun n => fockSectorSpectral_differentiableOn μ ω hω hω_nn φ v n)
          (isOpen_lt continuous_const continuous_im)
          (fun n z hz => fockSectorSpectral_norm_le μ ω hω_nn φ v n (le_of_lt hz))
      have hcoeff : ∀ r : ℝ, F (-r : ℝ) = inner ℂ φ (DotProduct.fockUnitary μ ω hω r v) := by
        intro r
        rw [lp.inner_eq_tsum]
        refine tsum_congr fun n => ?_
        change fockSectorSpectral μ ω φ v n (-r : ℝ) =
          inner ℂ (φ n).1 (DotProduct.fockUnitary μ ω hω r v n).1
        rw [MeasureTheory.L2.inner_def]
        refine integral_congr_ae ?_
        filter_upwards [DotProduct.fockUnitary_apply_sector_ae μ ω hω r v n] with k hk
        rw [hk]
        simp only [RCLike.inner_apply, starRingEnd_apply]
        have hexp : Complex.exp (Complex.I * ((-r : ℝ) : ℂ) * ((∑ i, ω (k i) : ℝ) : ℂ)) =
            Complex.exp (((-(r * ∑ i, ω (k i)) : ℝ) : ℂ) * Complex.I) := by
          congr 1; push_cast; ring
        rw [hexp]
        ring
      have hF_zero : ∀ z : ℂ, 0 ≤ z.im → F z = 0 := by
        refine holomorphic_upperHalfPlane_zero_on_interval (a := -b) (b := -a) (by linarith)
          hdiff hcont ?_
        intro s hs
        have hneg : -s ∈ Set.Ioo a b := ⟨by linarith [hs.2], by linarith [hs.1]⟩
        simpa [Complex.ofReal_neg] using (hcoeff (-s)).trans (hφ_ortho (-s) hneg v hv)
      have h0 := hF_zero (-t : ℝ) (by simp)
      rw [← hcoeff t]
      simpa using h0
    let K_ker : Submodule ℂ (DotProduct.momentumFock μ) := (Submodule.span ℂ {φ})ᗮ
    have hK_closed : IsClosed (K_ker : Set (DotProduct.momentumFock μ)) :=
      Submodule.isClosed_orthogonal (Submodule.span ℂ {φ})
    have hle : K₂ ≤ K_ker := by
      apply Submodule.topologicalClosure_minimal
      · refine Submodule.span_le.mpr ?_
        rintro _ ⟨t, v, hv, rfl⟩
        rw [SetLike.mem_coe, Submodule.mem_orthogonal]
        intro u hu
        rcases Submodule.mem_span_singleton.mp hu with ⟨c, rfl⟩
        rw [inner_smul_left, hφ_all t v hv, mul_zero]
      · exact hK_closed
    have hmem_ker : y ∈ K_ker := hle hy
    exact hmem_ker φ (Submodule.subset_span rfl)

end GeneralFockReehSchlieder

/-- **Reeh–Schlieder Time-Interval Cyclicity on Fock Space:**
For any open time interval `(a, b)` (`a < b`) and any subset `S : Set H`, evolving `S` by
`DotProduct.fockUnitary` over `(a, b)` generates the same closed linear subspace as evolving `S`
over all times `ℝ`. -/
theorem reeh_schlieder_time_interval_fock {n : ℕ} (m : ℝ) {a b : ℝ} (hab : a < b)
    (S : Set (DotProduct.momentumFock (volume : Measure (EuclideanSpace ℝ (Fin (n + 1)))))) :
    (Submodule.span ℂ {y | ∃ t ∈ Set.Ioo a b, ∃ v ∈ S,
        y = DotProduct.fockUnitary (volume : Measure (EuclideanSpace ℝ (Fin (n + 1))))
          (DotProduct.modeDispersion m) (DotProduct.modeDispersion_measurable m) t v}).topologicalClosure =
      (Submodule.span ℂ {y | ∃ t : ℝ, ∃ v ∈ S,
        y = DotProduct.fockUnitary (volume : Measure (EuclideanSpace ℝ (Fin (n + 1))))
          (DotProduct.modeDispersion m) (DotProduct.modeDispersion_measurable m) t v}).topologicalClosure :=
  fockUnitary_time_interval_span (volume : Measure (EuclideanSpace ℝ (Fin (n + 1))))
    (DotProduct.modeDispersion m) (DotProduct.modeDispersion_measurable m)
    (fun _ => Real.sqrt_nonneg _) hab S

end Part1_ReehSchlieder

section Part2_SeparatingVacuum

/-- **Separating Property of a Cyclic Vacuum:**
If `Ω` is cyclic for a family `ℬ` of bounded operators (`Dense (span ℂ {B Ω | B ∈ ℬ})`)
and `A` commutes with every `B ∈ ℬ`, then `A Ω = 0` implies `A = 0`. -/
theorem vacuum_separating_of_cyclic_commuting {H : Type*}
    [NormedAddCommGroup H] [InnerProductSpace ℂ H]
    (Ω : H) (A : H →L[ℂ] H) (ℬ : Set (H →L[ℂ] H))
    (hdense : Dense (Submodule.span ℂ {B Ω | B ∈ ℬ} : Set H))
    (hcomm : ∀ B ∈ ℬ, A.comp B = B.comp A)
    (hAΩ : A Ω = 0) :
    A = 0 := by
  apply ContinuousLinearMap.ext_on hdense
  rintro _ ⟨B, hB, rfl⟩
  calc A (B Ω) = (A.comp B) Ω := rfl
    _ = (B.comp A) Ω := by rw [hcomm B hB]
    _ = B (A Ω) := rfl
    _ = B 0 := by rw [hAΩ]
    _ = 0 := map_zero B

/-- **Strict Local Vacuum Fluctuations:**
Under the same cyclic commuting hypotheses, every nonzero orthogonal projection `P_K`
commuting with `ℬ` has strictly positive vacuum expectation `0 < ‖P_K Ω‖²`. -/
theorem local_proj_vacuum_pos {H : Type*}
    [NormedAddCommGroup H] [InnerProductSpace ℂ H] [CompleteSpace H]
    (Ω : H) (ℬ : Set (H →L[ℂ] H))
    (hdense : Dense (Submodule.span ℂ {B Ω | B ∈ ℬ} : Set H))
    (K : ClosedSubmodule ℂ H) (hK : K ≠ ⊥)
    (hcomm : ∀ B ∈ ℬ, K.toSubmodule.starProjection.comp B = B.comp K.toSubmodule.starProjection) :
    0 < ‖K.toSubmodule.starProjection Ω‖ ^ 2 := by
  by_contra hle
  have hsq : ‖K.toSubmodule.starProjection Ω‖ ^ 2 = 0 :=
    le_antisymm (not_lt.mp hle) (sq_nonneg _)
  have hΩ0 : K.toSubmodule.starProjection Ω = 0 := by
    rw [sq_eq_zero_iff, norm_eq_zero] at hsq
    exact hsq
  have hP0 : K.toSubmodule.starProjection = 0 :=
    vacuum_separating_of_cyclic_commuting Ω K.toSubmodule.starProjection ℬ hdense hcomm hΩ0
  have hne : K.toSubmodule ≠ ⊥ := fun h => hK (ClosedSubmodule.toSubmodule_injective h)
  obtain ⟨x, hxK, hx0⟩ := Submodule.exists_mem_ne_zero_of_ne_bot hne
  have hpx : K.toSubmodule.starProjection x = x := Submodule.starProjection_eq_self_iff.mpr hxK
  rw [hP0, _root_.zero_apply] at hpx
  exact hx0 hpx.symm

end Part2_SeparatingVacuum

section Part3_SpacelikePositivity

/-- For `ħ > 0`, `m > 0`, and `w > 0`, `physicalHeatKernel D ħ m w` is real and strictly positive. -/
theorem physicalHeatKernel_pos_of_pos (D : ℕ) {ħ m w : ℝ}
    (hħ : 0 < ħ) (hm : 0 < m) (hw : 0 < w) :
    0 < (DotProduct.Extension.physicalHeatKernel D ħ m (w : ℂ)).re ∧
      (DotProduct.Extension.physicalHeatKernel D ħ m (w : ℂ)).im = 0 := by
  let r : ℝ → ℝ := fun t => t ^ (-(D : ℝ) / 2) * Real.exp (-m ^ 2 * t - w / (4 * t))
  have hr_eq : ∀ t ∈ Set.Ioi (0 : ℝ),
      DotProduct.heatKernelIntegrand D m (w : ℂ) t = (r t : ℂ) := by
    intro t (_ : 0 < t)
    unfold DotProduct.heatKernelIntegrand
    dsimp only [r]
    have harg : (-((m ^ 2 * t : ℝ) : ℂ) - (w : ℂ) / (4 * (t : ℂ))) =
        ((-m ^ 2 * t - w / (4 * t) : ℝ) : ℂ) := by
      push_cast; ring
    rw [harg, ← Complex.ofReal_exp, ← Complex.ofReal_mul]
  have hint_c : IntegrableOn (fun t => (r t : ℂ)) (Set.Ioi (0 : ℝ)) := by
    have hi := DotProduct.heatKernel_integrableOn D hm (w := (w : ℂ)) (by simpa using hw)
    exact hi.congr_fun (fun t ht => hr_eq t ht) measurableSet_Ioi
  have hint_r : IntegrableOn r (Set.Ioi (0 : ℝ)) := by
    have hre := Complex.reCLM.integrable_comp hint_c
    change Integrable (fun t => ((r t : ℂ)).re) (volume.restrict (Set.Ioi (0 : ℝ))) at hre
    simpa [IntegrableOn] using hre
  have hheat_eq : DotProduct.heatKernel D m (w : ℂ) =
      ((∫ t in Set.Ioi (0 : ℝ), r t : ℝ) : ℂ) := by
    unfold DotProduct.heatKernel
    rw [setIntegral_congr_fun measurableSet_Ioi hr_eq]
    exact integral_ofReal
  have hr_nonneg : ∀ t ∈ Set.Ioi (0 : ℝ), 0 ≤ r t := fun t ht =>
    mul_nonneg (Real.rpow_nonneg (le_of_lt ht) _) (Real.exp_nonneg _)
  let c : ℝ := (2 : ℝ) ^ (-(D : ℝ) / 2) * Real.exp (-m ^ 2 * 2 - w / 4)
  have hc_pos : 0 < c := mul_pos (Real.rpow_pos_of_pos two_pos _) (Real.exp_pos _)
  have hIcc_sub : Set.Icc (1 : ℝ) 2 ⊆ Set.Ioi (0 : ℝ) := fun t ht => lt_of_lt_of_le zero_lt_one ht.1
  have hr_lower : ∀ t ∈ Set.Icc (1 : ℝ) 2, c ≤ r t := by
    intro t ht
    have ht_pos : 0 < t := lt_of_lt_of_le zero_lt_one ht.1
    have hpow : (2 : ℝ) ^ (-(D : ℝ) / 2) ≤ t ^ (-(D : ℝ) / 2) :=
      Real.rpow_le_rpow_of_nonpos ht_pos ht.2 (by linarith [Nat.cast_nonneg (α := ℝ) D])
    have hexp : Real.exp (-m ^ 2 * 2 - w / 4) ≤ Real.exp (-m ^ 2 * t - w / (4 * t)) := by
      apply Real.exp_le_exp.mpr
      have hm_le : -m ^ 2 * 2 ≤ -m ^ 2 * t := by nlinarith [ht.2]
      have hw_le : w / (4 * t) ≤ w / 4 := by
        apply div_le_div_of_nonneg_left hw.le (by positivity) (by linarith [ht.1])
      linarith
    exact mul_le_mul hpow hexp (Real.exp_nonneg _) (Real.rpow_nonneg ht_pos.le _)
  have hconst_int : IntegrableOn (fun _ : ℝ => c) (Set.Icc (1 : ℝ) 2) :=
    integrableOn_const (by simp)
  have hr_int_Icc : IntegrableOn r (Set.Icc (1 : ℝ) 2) := hint_r.mono_set hIcc_sub
  have hint_pos : 0 < ∫ t in Set.Ioi (0 : ℝ), r t := by
    have h1 : c = ∫ _ in Set.Icc (1 : ℝ) 2, c := by
      simp [smul_eq_mul]
      ring
    have h2 : ∫ _ in Set.Icc (1 : ℝ) 2, c ≤ ∫ t in Set.Icc (1 : ℝ) 2, r t :=
      setIntegral_mono_on hconst_int hr_int_Icc measurableSet_Icc hr_lower
    have h3 : ∫ t in Set.Icc (1 : ℝ) 2, r t ≤ ∫ t in Set.Ioi (0 : ℝ), r t :=
      setIntegral_mono_set hint_r (ae_restrict_of_forall_mem measurableSet_Ioi hr_nonneg)
        (LE.le.eventuallySubset hIcc_sub)
    linarith
  let scale : ℝ := ħ * (4 * Real.pi) ^ (-(D : ℝ) / 2)
  have hscale_pos : 0 < scale :=
    mul_pos hħ (Real.rpow_pos_of_pos (by positivity) _)
  have hphys : DotProduct.Extension.physicalHeatKernel D ħ m (w : ℂ) =
      ((scale * ∫ t in Set.Ioi (0 : ℝ), r t : ℝ) : ℂ) := by
    unfold DotProduct.Extension.physicalHeatKernel
    rw [hheat_eq, ← Complex.ofReal_mul]
  rw [hphys]
  exact ⟨by simpa using mul_pos hscale_pos hint_pos, by simp⟩

/-- **Strict Positivity of Spacelike Vacuum Correlations:**
For any two nonzero nonnegative compactly supported real Schwartz test functions `f, g`
with spacelike-separated supports, `(inner ℂ Ω (W f (W g Ω)).1).re > 0`. -/
theorem spacelike_vacuum_correlation_pos {d : ℕ} {ħ m : ℝ}
    (hħ : 0 < ħ) (hm : 0 < m)
    (f g : 𝓢(DotProduct.Spacetime d, ℝ))
    (hf_ne : f ≠ 0) (hg_ne : g ≠ 0)
    (hf_nn : ∀ p, 0 ≤ f p) (hg_nn : ∀ p, 0 ≤ g p)
    (hf_supp : HasCompactSupport f) (hg_supp : HasCompactSupport g)
    (hsep : ∀ p ∈ tsupport f, ∀ q ∈ tsupport g, |p.1 - q.1| < ‖p.2 - q.2‖) :
    let W := fun h => DotProduct.Extension.unitaryWightmanField d ħ m hħ.le hm
      (DotProduct.FeatureDensity.ofRealSchwartz h)
    0 < (inner ℂ (DotProduct.fockVacuum (volume : Measure (EuclideanSpace ℝ (Fin d))))
      (W f (W g (DotProduct.fockVacuumFin (volume : Measure (EuclideanSpace ℝ (Fin d)))))).1).re := by
  intro W
  rw [DotProduct.Extension.spacelike_vacuum_two_point_heat hħ.le hm f g hf_supp hg_supp hsep]
  let w : DotProduct.Spacetime d × DotProduct.Spacetime d → ℝ :=
    fun r => ‖r.1.2 - r.2.2‖ ^ 2 - (r.1.1 - r.2.1) ^ 2
  let F : DotProduct.Spacetime d × DotProduct.Spacetime d → ℂ :=
    fun r => (f r.1 : ℂ) * (g r.2 : ℂ) * DotProduct.Extension.physicalHeatKernel (d + 1) ħ m (w r : ℂ)
  change 0 < (∫ r, F r).re
  let K : Set (DotProduct.Spacetime d × DotProduct.Spacetime d) :=
    tsupport f ×ˢ tsupport g
  have hK_comp : IsCompact K := hf_supp.isCompact.prod hg_supp.isCompact
  have hw_cont : Continuous w := by
    unfold w; fun_prop
  have hw_pos_on_K : ∀ r ∈ K, 0 < w r := by
    intro r hr
    have hlt := hsep r.1 hr.1 r.2 hr.2
    have hsq : (r.1.1 - r.2.1) ^ 2 < ‖r.1.2 - r.2.2‖ ^ 2 := by
      have habs : |r.1.1 - r.2.1| ^ 2 < ‖r.1.2 - r.2.2‖ ^ 2 :=
        sq_lt_sq' (by linarith [abs_nonneg (r.1.1 - r.2.1)]) hlt
      simpa [sq_abs] using habs
    linarith
  have hphys_cont : ContinuousOn (fun z : ℂ => DotProduct.Extension.physicalHeatKernel (d + 1) ħ m z)
      {z : ℂ | 0 < z.re} := by
    unfold DotProduct.Extension.physicalHeatKernel
    exact continuousOn_const.mul (DotProduct.heatKernel_differentiableOn (d + 1) hm).continuousOn
  have hF_cont_K : ContinuousOn F K := by
    refine ((Complex.continuous_ofReal.comp (f.continuous.comp continuous_fst)).mul
      (Complex.continuous_ofReal.comp (g.continuous.comp continuous_snd))).continuousOn.mul ?_
    refine hphys_cont.comp (Complex.continuous_ofReal.comp hw_cont).continuousOn ?_
    intro r hr
    simpa using hw_pos_on_K r hr
  have hF_supp : Function.support F ⊆ K := by
    intro r hr
    by_contra hrK
    apply hr
    have hzero : f r.1 = 0 ∨ g r.2 = 0 := by
      by_contra h
      push Not at h
      exact hrK ⟨subset_tsupport _ h.1, subset_tsupport _ h.2⟩
    rcases hzero with h | h <;> simp [F, h]
  obtain ⟨C, hC⟩ := hK_comp.bddAbove_image
    ((hphys_cont.comp (Complex.continuous_ofReal.comp hw_cont).continuousOn
      (fun r hr => by simpa using hw_pos_on_K r hr)).norm)
  have ha_int : Integrable (fun r : DotProduct.Spacetime d × DotProduct.Spacetime d =>
      ‖(f r.1 : ℂ) * (g r.2 : ℂ)‖) :=
    ((f.continuous.integrable_of_hasCompactSupport hf_supp).ofReal (𝕜 := ℂ) |>.mul_prod
      ((g.continuous.integrable_of_hasCompactSupport hg_supp).ofReal (𝕜 := ℂ))).norm
  have hF_ae : AEStronglyMeasurable F volume := by
    have hK_meas : MeasurableSet K := hK_comp.isClosed.measurableSet
    have hF_on_K : AEStronglyMeasurable (K.indicator F) volume :=
      (aestronglyMeasurable_indicator_iff hK_meas).mpr (hF_cont_K.aestronglyMeasurable hK_meas)
    rwa [Set.indicator_eq_self.mpr hF_supp] at hF_on_K
  have hF_int : Integrable F := by
    refine (ha_int.const_mul (|C| + 1)).mono' hF_ae (ae_of_all _ fun r => ?_)
    by_cases hrK : r ∈ K
    · have hnorm_le : ‖DotProduct.Extension.physicalHeatKernel (d + 1) ħ m (w r : ℂ)‖ ≤ |C| + 1 := by
        have hmem : ‖DotProduct.Extension.physicalHeatKernel (d + 1) ħ m (w r : ℂ)‖ ∈
            (fun r => ‖DotProduct.Extension.physicalHeatKernel (d + 1) ħ m (w r : ℂ)‖) '' K :=
          ⟨r, hrK, rfl⟩
        exact (hC hmem).trans (le_trans (le_abs_self C) (by linarith))
      change ‖(f r.1 : ℂ) * (g r.2 : ℂ) *
          DotProduct.Extension.physicalHeatKernel (d + 1) ħ m (w r : ℂ)‖ ≤
        (|C| + 1) * ‖(f r.1 : ℂ) * (g r.2 : ℂ)‖
      rw [norm_mul, mul_comm]
      exact mul_le_mul_of_nonneg_right hnorm_le (norm_nonneg _)
    · have hzero : f r.1 = 0 ∨ g r.2 = 0 := by
        by_contra h
        push Not at h
        exact hrK ⟨subset_tsupport _ h.1, subset_tsupport _ h.2⟩
      rcases hzero with h | h <;> simp [F, h]
  have hre_comm := Complex.reCLM.integral_comp_comm hF_int
  change ∫ r, (F r).re = (∫ r, F r).re at hre_comm
  rw [← hre_comm]
  have hF_re_int : Integrable (fun r => (F r).re) := Complex.reCLM.integrable_comp hF_int
  have hF_re_nn : ∀ r, 0 ≤ (F r).re := by
    intro r
    by_cases hrK : r ∈ K
    · obtain ⟨hpos, him⟩ := physicalHeatKernel_pos_of_pos (d + 1) hħ hm (hw_pos_on_K r hrK)
      have hprod : (F r).re = f r.1 * g r.2 *
          (DotProduct.Extension.physicalHeatKernel (d + 1) ħ m (w r : ℂ)).re := by
        dsimp [F]
        simp [Complex.mul_re, him]
      rw [hprod]
      exact mul_nonneg (mul_nonneg (hf_nn r.1) (hg_nn r.2)) hpos.le
    · have hzero : f r.1 = 0 ∨ g r.2 = 0 := by
        by_contra h
        push Not at h
        exact hrK ⟨subset_tsupport _ h.1, subset_tsupport _ h.2⟩
      rcases hzero with h | h <;> simp [F, h]
  obtain ⟨p₀, hp₀⟩ : ∃ p₀, f p₀ ≠ 0 := by
    by_contra h; push Not at h; apply hf_ne; ext p; exact h p
  obtain ⟨q₀, hq₀⟩ : ∃ q₀, g q₀ ≠ 0 := by
    by_contra h; push Not at h; apply hg_ne; ext q; exact h q
  let r₀ : DotProduct.Spacetime d × DotProduct.Spacetime d := (p₀, q₀)
  have hr₀_K : r₀ ∈ K := ⟨subset_tsupport _ hp₀, subset_tsupport _ hq₀⟩
  let U_sep : Set (DotProduct.Spacetime d × DotProduct.Spacetime d) :=
    {r | |r.1.1 - r.2.1| < ‖r.1.2 - r.2.2‖}
  have hU_open : IsOpen U_sep :=
    isOpen_lt
      (f := fun r : DotProduct.Spacetime d × DotProduct.Spacetime d => |r.1.1 - r.2.1|)
      (g := fun r : DotProduct.Spacetime d × DotProduct.Spacetime d => ‖r.1.2 - r.2.2‖)
      (by fun_prop) (by fun_prop)
  have hr₀_U : r₀ ∈ U_sep := hsep p₀ hr₀_K.1 q₀ hr₀_K.2
  have hw_pos_U : ∀ r ∈ U_sep, 0 < w r := by
    intro r hr
    change |r.1.1 - r.2.1| < ‖r.1.2 - r.2.2‖ at hr
    have hsq : (r.1.1 - r.2.1) ^ 2 < ‖r.1.2 - r.2.2‖ ^ 2 := by
      have habs : |r.1.1 - r.2.1| ^ 2 < ‖r.1.2 - r.2.2‖ ^ 2 :=
        sq_lt_sq' (by linarith [abs_nonneg (r.1.1 - r.2.1), norm_nonneg (r.1.2 - r.2.2)]) hr
      simpa [sq_abs] using habs
    linarith
  have hF_re_cont_U : ContinuousOn (fun r => (F r).re) U_sep := by
    refine Complex.continuous_re.continuousOn.comp ?_ (mapsTo_univ _ _)
    refine ((Complex.continuous_ofReal.comp (f.continuous.comp continuous_fst)).mul
      (Complex.continuous_ofReal.comp (g.continuous.comp continuous_snd))).continuousOn.mul ?_
    refine hphys_cont.comp (Complex.continuous_ofReal.comp hw_cont).continuousOn ?_
    intro r hr
    simpa using hw_pos_U r hr
  have hr₀_pos : 0 < (F r₀).re := by
    obtain ⟨hpos, him⟩ := physicalHeatKernel_pos_of_pos (d + 1) hħ hm (hw_pos_on_K r₀ hr₀_K)
    have hprod : (F r₀).re = f p₀ * g q₀ *
        (DotProduct.Extension.physicalHeatKernel (d + 1) ħ m (w r₀ : ℂ)).re := by
      dsimp [F, r₀]
      simp [Complex.mul_re]
    rw [hprod]
    have hf_pos : 0 < f p₀ := lt_of_le_of_ne (hf_nn p₀) hp₀.symm
    have hg_pos : 0 < g q₀ := lt_of_le_of_ne (hg_nn q₀) hq₀.symm
    exact mul_pos (mul_pos hf_pos hg_pos) hpos
  have hcontAt : ContinuousAt (fun r => (F r).re) r₀ :=
    hF_re_cont_U.continuousAt (hU_open.mem_nhds hr₀_U)
  obtain ⟨δ, hδ_pos, hball⟩ := Metric.continuousAt_iff.mp hcontAt ((F r₀).re / 2) (half_pos hr₀_pos)
  let δ' : ℝ := δ / 4
  have hδ'_pos : 0 < δ' := by positivity
  let B₁ : Set (DotProduct.Spacetime d) := Metric.ball p₀.1 δ' ×ˢ Metric.ball p₀.2 δ'
  let B₂ : Set (DotProduct.Spacetime d) := Metric.ball q₀.1 δ' ×ˢ Metric.ball q₀.2 δ'
  let B : Set (DotProduct.Spacetime d × DotProduct.Spacetime d) := B₁ ×ˢ B₂
  have hB_sub : B ⊆ Metric.ball r₀ δ := by
    rintro ⟨⟨t₁, x₁⟩, ⟨t₂, x₂⟩⟩ ⟨⟨ht₁, hx₁⟩, ⟨ht₂, hx₂⟩⟩
    rw [Metric.mem_ball, Prod.dist_eq, max_lt_iff, Prod.dist_eq, max_lt_iff,
      Prod.dist_eq, max_lt_iff]
    refine ⟨⟨?_, ?_⟩, ⟨?_, ?_⟩⟩ <;>
      exact lt_trans (by simpa [B₁, B₂] using ‹_›) (by dsimp [δ']; linarith)
  have hB_meas : MeasurableSet B :=
    ((Metric.isOpen_ball.measurableSet.prod Metric.isOpen_ball.measurableSet).prod
      (Metric.isOpen_ball.measurableSet.prod Metric.isOpen_ball.measurableSet))
  have hvol_B1 : 0 < volume B₁ ∧ volume B₁ < ⊤ := by
    dsimp [B₁]
    rw [Measure.volume_eq_prod, Measure.prod_prod]
    have h1 : 0 < (volume : Measure ℝ) (Metric.ball p₀.1 δ') :=
      Metric.measure_ball_pos volume p₀.1 hδ'_pos
    have h2 : (volume : Measure ℝ) (Metric.ball p₀.1 δ') < ⊤ := measure_ball_lt_top
    have h3 : 0 < (volume : Measure (EuclideanSpace ℝ (Fin d))) (Metric.ball p₀.2 δ') :=
      Metric.measure_ball_pos volume p₀.2 hδ'_pos
    have h4 : (volume : Measure (EuclideanSpace ℝ (Fin d))) (Metric.ball p₀.2 δ') < ⊤ :=
      measure_ball_lt_top
    exact ⟨ENNReal.mul_pos h1.ne' h3.ne', ENNReal.mul_lt_top h2 h4⟩
  have hvol_B2 : 0 < volume B₂ ∧ volume B₂ < ⊤ := by
    dsimp [B₂]
    rw [Measure.volume_eq_prod, Measure.prod_prod]
    have h1 : 0 < (volume : Measure ℝ) (Metric.ball q₀.1 δ') :=
      Metric.measure_ball_pos volume q₀.1 hδ'_pos
    have h2 : (volume : Measure ℝ) (Metric.ball q₀.1 δ') < ⊤ := measure_ball_lt_top
    have h3 : 0 < (volume : Measure (EuclideanSpace ℝ (Fin d))) (Metric.ball q₀.2 δ') :=
      Metric.measure_ball_pos volume q₀.2 hδ'_pos
    have h4 : (volume : Measure (EuclideanSpace ℝ (Fin d))) (Metric.ball q₀.2 δ') < ⊤ :=
      measure_ball_lt_top
    exact ⟨ENNReal.mul_pos h1.ne' h3.ne', ENNReal.mul_lt_top h2 h4⟩
  have hvol_B : 0 < volume B ∧ volume B < ⊤ := by
    dsimp [B]
    rw [Measure.volume_eq_prod, Measure.prod_prod]
    exact ⟨ENNReal.mul_pos hvol_B1.1.ne' hvol_B2.1.ne', ENNReal.mul_lt_top hvol_B1.2 hvol_B2.2⟩
  have hB_pos : 0 < (volume B).toReal := ENNReal.toReal_pos hvol_B.1.ne' hvol_B.2.ne
  have hlower : ∀ r ∈ B, (F r₀).re / 2 ≤ (F r).re := by
    intro r hr
    have hd : dist (F r).re (F r₀).re < (F r₀).re / 2 := hball (hB_sub hr)
    rw [Real.dist_eq] at hd
    linarith [(abs_lt.mp hd).1]
  have hconst_int : IntegrableOn (fun _ => (F r₀).re / 2) B :=
    integrableOn_const hvol_B.2.ne
  have h1 : 0 < ((F r₀).re / 2) * (volume B).toReal := mul_pos (half_pos hr₀_pos) hB_pos
  have h2 : ((F r₀).re / 2) * (volume B).toReal = ∫ _ in B, (F r₀).re / 2 := by
    rw [MeasureTheory.setIntegral_const, smul_eq_mul, Measure.real_def, mul_comm]
  have h3 : ∫ _ in B, (F r₀).re / 2 ≤ ∫ r in B, (F r).re :=
    setIntegral_mono_on hconst_int hF_re_int.integrableOn hB_meas hlower
  have h4 : ∫ r in B, (F r).re ≤ ∫ r, (F r).re :=
    setIntegral_le_integral hF_re_int (ae_of_all _ hF_re_nn)
  linarith

end Part3_SpacelikePositivity

section Part4_PPT_UDW_Harvesting

/-- Partial transpose on subsystem `B` of a two-qubit operator `M : Matrix (Fin 2 × Fin 2) (Fin 2 × Fin 2) ℂ`. -/
def partialTransposeB (M : Matrix (Fin 2 × Fin 2) (Fin 2 × Fin 2) ℂ) :
    Matrix (Fin 2 × Fin 2) (Fin 2 × Fin 2) ℂ :=
  fun (i, j) (k, l) => M (i, l) (k, j)

theorem partialTransposeB_add (M N : Matrix (Fin 2 × Fin 2) (Fin 2 × Fin 2) ℂ) :
    partialTransposeB (M + N) = partialTransposeB M + partialTransposeB N := by
  ext ⟨i, j⟩ ⟨k, l⟩; rfl

theorem partialTransposeB_smul (c : ℂ) (M : Matrix (Fin 2 × Fin 2) (Fin 2 × Fin 2) ℂ) :
    partialTransposeB (c • M) = c • partialTransposeB M := by
  ext ⟨i, j⟩ ⟨k, l⟩; rfl

theorem partialTransposeB_kronecker (A B : Matrix (Fin 2) (Fin 2) ℂ) :
    partialTransposeB (Matrix.kronecker A B) = Matrix.kronecker A Bᵀ := by
  ext ⟨i, j⟩ ⟨k, l⟩
  simp [partialTransposeB, Matrix.kroneckerMap_apply]

/-- A two-qubit matrix is separable if it is a finite convex combination of product positive
semidefinite matrices `ρA k ⊗ₖ ρB k`. -/
def IsSeparable2Qubit (ρ : Matrix (Fin 2 × Fin 2) (Fin 2 × Fin 2) ℂ) : Prop :=
  ∃ (k : ℕ) (w : Fin k → ℝ) (ρA ρB : Fin k → Matrix (Fin 2) (Fin 2) ℂ),
    (∀ i, 0 ≤ w i) ∧ (∑ i, w i = 1) ∧
    (∀ i, (ρA i).PosSemidef) ∧ (∀ i, (ρB i).PosSemidef) ∧
    ρ = ∑ i, (w i : ℂ) • Matrix.kronecker (ρA i) (ρB i)

private lemma partialTransposeB_finset_sum {ι : Type*} (s : Finset ι)
    (f : ι → Matrix (Fin 2 × Fin 2) (Fin 2 × Fin 2) ℂ) :
    partialTransposeB (∑ i ∈ s, f i) = ∑ i ∈ s, partialTransposeB (f i) := by
  let L : Matrix (Fin 2 × Fin 2) (Fin 2 × Fin 2) ℂ →+
      Matrix (Fin 2 × Fin 2) (Fin 2 × Fin 2) ℂ :=
    { toFun := partialTransposeB
      map_zero' := by ext ⟨i, j⟩ ⟨k, l⟩; rfl
      map_add' := partialTransposeB_add }
  exact map_sum L f s

private lemma posSemidef_finset_sum {ι n : Type*} [Fintype n] (s : Finset ι)
    (f : ι → Matrix n n ℂ) (hf : ∀ i ∈ s, (f i).PosSemidef) :
    (∑ i ∈ s, f i).PosSemidef :=
  Finset.sum_induction f (fun M => M.PosSemidef) (fun _ _ ha hb => ha.add hb)
    Matrix.PosSemidef.zero hf

/-- **Peres–Horodecki Positive Partial Transpose (PPT) Criterion:**
Every separable two-qubit state has a positive semidefinite partial transpose. -/
theorem ppt_of_separable {ρ : Matrix (Fin 2 × Fin 2) (Fin 2 × Fin 2) ℂ}
    (hρ : IsSeparable2Qubit ρ) : (partialTransposeB ρ).PosSemidef := by
  rcases hρ with ⟨k, w, ρA, ρB, hw, _, hA, hB, rfl⟩
  rw [partialTransposeB_finset_sum]
  refine posSemidef_finset_sum Finset.univ _ fun i _ => ?_
  rw [partialTransposeB_smul, partialTransposeB_kronecker]
  simpa [Complex.real_smul] using ((hA i).kronecker (hB i).transpose).smul (hw i)

/-- **Entanglement Witness via Negative Partial Transpose:**
If `(partialTransposeB ρ)` is not positive semidefinite, then `ρ` is entangled (`¬ IsSeparable2Qubit ρ`). -/
theorem entangled_of_not_ppt {ρ : Matrix (Fin 2 × Fin 2) (Fin 2 × Fin 2) ℂ}
    (h : ¬ (partialTransposeB ρ).PosSemidef) : ¬ IsSeparable2Qubit ρ :=
  mt ppt_of_separable h

/-- Explicit two-qubit Unruh–DeWitt detector X-state in computational basis
`(0,0), (0,1), (1,0), (1,1)` with ground population `1 - L_AA - L_BB - d`,
single-detector excitation probabilities `L_AA, L_BB`, joint excitation `d`,
and two-photon coherence `M` between `(0,0)` and `(1,1)`. -/
def udwDensityMat (L_AA L_BB d : ℝ) (M : ℂ) :
    Matrix (Fin 2 × Fin 2) (Fin 2 × Fin 2) ℂ :=
  fun a b =>
    match a, b with
    | (0, 0), (0, 0) => ((1 - L_AA - L_BB - d : ℝ) : ℂ)
    | (0, 1), (0, 1) => (L_BB : ℂ)
    | (1, 0), (1, 0) => (L_AA : ℂ)
    | (1, 1), (1, 1) => (d : ℂ)
    | (0, 0), (1, 1) => M
    | (1, 1), (0, 0) => star M
    | _, _ => 0

theorem udwDensityMat_trace_one (L_AA L_BB d : ℝ) (M : ℂ) :
    (udwDensityMat L_AA L_BB d M).trace = 1 := by
  simp [Matrix.trace, Fintype.sum_prod_type, Fin.sum_univ_two, udwDensityMat]
  ring

theorem udwDensityMat_isHermitian (L_AA L_BB d : ℝ) (M : ℂ) :
    (udwDensityMat L_AA L_BB d M).IsHermitian := by
  ext ⟨i, j⟩ ⟨k, l⟩
  fin_cases i <;> fin_cases j <;> fin_cases k <;> fin_cases l <;>
    simp [udwDensityMat, Matrix.conjTranspose_apply]

theorem udwDensityMat_posSemidef {L_AA L_BB d : ℝ} {M : ℂ}
    (hAA : 0 ≤ L_AA) (hBB : 0 ≤ L_BB) (hd : 0 ≤ d)
    (hp0 : 0 ≤ 1 - L_AA - L_BB - d)
    (hM : ‖M‖ ^ 2 ≤ d * (1 - L_AA - L_BB - d)) :
    (udwDensityMat L_AA L_BB d M).PosSemidef := by
  refine Matrix.PosSemidef.of_dotProduct_mulVec_nonneg (udwDensityMat_isHermitian L_AA L_BB d M) ?_
  intro v
  let p₀ : ℝ := 1 - L_AA - L_BB - d
  have hre : star v ⬝ᵥ (udwDensityMat L_AA L_BB d M *ᵥ v) =
      ((p₀ * ‖v (0, 0)‖ ^ 2 + L_BB * ‖v (0, 1)‖ ^ 2 + L_AA * ‖v (1, 0)‖ ^ 2 + d * ‖v (1, 1)‖ ^ 2 +
        2 * (star (v (0, 0)) * M * v (1, 1)).re : ℝ) : ℂ) := by
    have hnorm00 : star (v (0, 0)) * v (0, 0) = (‖v (0, 0)‖ ^ 2 : ℂ) := by
      rw [← starRingEnd_apply, Complex.conj_mul']
    have hnorm01 : star (v (0, 1)) * v (0, 1) = (‖v (0, 1)‖ ^ 2 : ℂ) := by
      rw [← starRingEnd_apply, Complex.conj_mul']
    have hnorm10 : star (v (1, 0)) * v (1, 0) = (‖v (1, 0)‖ ^ 2 : ℂ) := by
      rw [← starRingEnd_apply, Complex.conj_mul']
    have hnorm11 : star (v (1, 1)) * v (1, 1) = (‖v (1, 1)‖ ^ 2 : ℂ) := by
      rw [← starRingEnd_apply, Complex.conj_mul']
    have hcross : star (v (0, 0)) * M * v (1, 1) + star (v (1, 1)) * star M * v (0, 0) =
        ((2 * (star (v (0, 0)) * M * v (1, 1)).re : ℝ) : ℂ) := by
      have hconj : star (v (1, 1)) * star M * v (0, 0) =
          (starRingEnd ℂ) (star (v (0, 0)) * M * v (1, 1)) := by
        rw [starRingEnd_apply]
        simp only [star_mul, star_star]
        ring
      rw [hconj, Complex.add_conj]
    simp only [dotProduct, Matrix.mulVec, Fintype.sum_prod_type, Fin.sum_univ_two, udwDensityMat,
      Fin.isValue, Pi.star_apply, zero_mul, add_zero, zero_add]
    calc star (v (0, 0)) * ((p₀ : ℂ) * v (0, 0) + M * v (1, 1)) +
          star (v (0, 1)) * ((L_BB : ℂ) * v (0, 1)) +
          (star (v (1, 0)) * ((L_AA : ℂ) * v (1, 0)) +
          star (v (1, 1)) * (star M * v (0, 0) + (d : ℂ) * v (1, 1)))
        = (p₀ : ℂ) * (star (v (0, 0)) * v (0, 0)) + (L_BB : ℂ) * (star (v (0, 1)) * v (0, 1)) +
            (L_AA : ℂ) * (star (v (1, 0)) * v (1, 0)) + (d : ℂ) * (star (v (1, 1)) * v (1, 1)) +
            (star (v (0, 0)) * M * v (1, 1) + star (v (1, 1)) * star M * v (0, 0)) := by ring
      _ = _ := by
        rw [hnorm00, hnorm01, hnorm10, hnorm11, hcross]
        push_cast; ring
  rw [hre, Complex.zero_le_real]
  have hcs : -(‖v (0, 0)‖ * ‖M‖ * ‖v (1, 1)‖) ≤ (star (v (0, 0)) * M * v (1, 1)).re := by
    have h1 : |(star (v (0, 0)) * M * v (1, 1)).re| ≤ ‖star (v (0, 0)) * M * v (1, 1)‖ :=
      Complex.abs_re_le_norm _
    have h2 : ‖star (v (0, 0)) * M * v (1, 1)‖ = ‖v (0, 0)‖ * ‖M‖ * ‖v (1, 1)‖ := by
      simp
    linarith [(abs_le.mp (h1.trans_eq h2)).1]
  have h22 : 0 ≤ p₀ * ‖v (0, 0)‖ ^ 2 + d * ‖v (1, 1)‖ ^ 2 - 2 * ‖v (0, 0)‖ * ‖M‖ * ‖v (1, 1)‖ := by
    rcases eq_or_lt_of_le hp0 with hp0_zero | hp0_pos
    · have hM0 : ‖M‖ = 0 := by
        have hle0 : ‖M‖ ^ 2 ≤ 0 := by simpa [← hp0_zero] using hM
        exact sq_eq_zero_iff.mp (le_antisymm hle0 (sq_nonneg _))
      rw [show p₀ = 0 from hp0_zero.symm, hM0]
      simp; positivity
    · have hmul : 0 ≤ p₀ * (p₀ * ‖v (0, 0)‖ ^ 2 + d * ‖v (1, 1)‖ ^ 2 -
          2 * ‖v (0, 0)‖ * ‖M‖ * ‖v (1, 1)‖) := by
        nlinarith [sq_nonneg (p₀ * ‖v (0, 0)‖ - ‖M‖ * ‖v (1, 1)‖),
          mul_nonneg (sub_nonneg.mpr hM) (sq_nonneg ‖v (1, 1)‖)]
      exact nonneg_of_mul_nonneg_right hmul hp0_pos
  have hmid : 0 ≤ L_BB * ‖v (0, 1)‖ ^ 2 + L_AA * ‖v (1, 0)‖ ^ 2 := by positivity
  linarith

/-- **Unruh–DeWitt Vacuum Entanglement Harvesting (NPT Witness):**
Whenever `0 ≤ L_AA`, `0 ≤ L_BB`, and the nonlocal coherence exceeds the local noise
(`L_AA * L_BB < ‖M‖²`), the partial transpose `partialTransposeB (udwDensityMat L_AA L_BB d M)`
has a strictly negative eigenvalue on the `((0,1), (1,0))` subspace and fails `.PosSemidef`. -/
theorem udw_harvesting_not_ppt {L_AA L_BB d : ℝ} {M : ℂ}
    (hAA : 0 ≤ L_AA) (hBB : 0 ≤ L_BB) (hM : L_AA * L_BB < ‖M‖ ^ 2) :
    ¬ (partialTransposeB (udwDensityMat L_AA L_BB d M)).PosSemidef := by
  intro hpsd
  let Δ : ℝ := ‖M‖ ^ 2 - L_AA * L_BB
  have hΔ : 0 < Δ := sub_pos.mpr hM
  let s : ℝ := Δ / (2 * L_AA + 1)
  have hs_pos : 0 < s := div_pos hΔ (by positivity)
  let t : ℝ := L_BB + s
  let v : Fin 2 × Fin 2 → ℂ := fun p =>
    match p with
    | (0, 1) => -M
    | (1, 0) => (t : ℂ)
    | _ => 0
  have hnonneg := hpsd.dotProduct_mulVec_nonneg v
  have hval : star v ⬝ᵥ (partialTransposeB (udwDensityMat L_AA L_BB d M) *ᵥ v) =
      ((L_BB * ‖M‖ ^ 2 + L_AA * t ^ 2 - 2 * t * ‖M‖ ^ 2 : ℝ) : ℂ) := by
    have hMsq : (starRingEnd ℂ) M * M = (‖M‖ ^ 2 : ℂ) := by
      rw [Complex.conj_mul']
    have hrearr : star v ⬝ᵥ (partialTransposeB (udwDensityMat L_AA L_BB d M) *ᵥ v) =
        (L_BB : ℂ) * ((starRingEnd ℂ) M * M) + (L_AA : ℂ) * ((t : ℂ) * (t : ℂ)) -
          2 * (t : ℂ) * ((starRingEnd ℂ) M * M) := by
      simp only [dotProduct, Matrix.mulVec, Fintype.sum_prod_type, Fin.sum_univ_two,
        partialTransposeB, udwDensityMat, v, Fin.isValue, Pi.star_apply, zero_mul, add_zero, zero_add,
        Complex.star_def, Complex.conj_ofReal, map_neg]
      ring
    rw [hrearr, hMsq]
    push_cast; ring
  rw [hval, Complex.zero_le_real] at hnonneg
  have hL_s : L_AA * s < 2 * Δ := by
    have h1 : L_AA < 2 * (2 * L_AA + 1) := by linarith
    calc L_AA * s = (L_AA / (2 * L_AA + 1)) * Δ := by dsimp [s]; ring
      _ < 2 * Δ := mul_lt_mul_of_pos_right ((div_lt_iff₀ (by positivity)).mpr h1) hΔ
  have hneg : L_BB * ‖M‖ ^ 2 + L_AA * t ^ 2 - 2 * t * ‖M‖ ^ 2 < 0 := by
    have halg : L_BB * ‖M‖ ^ 2 + L_AA * t ^ 2 - 2 * t * ‖M‖ ^ 2 =
        -L_BB * Δ - s * (2 * Δ - L_AA * s) := by
      dsimp [t, Δ]; ring
    rw [halg]
    have hterm1 : 0 ≤ L_BB * Δ := mul_nonneg hBB hΔ.le
    have hterm2 : 0 < s * (2 * Δ - L_AA * s) := mul_pos hs_pos (sub_pos.mpr hL_s)
    linarith
  linarith

/-- **Unruh–DeWitt Vacuum Entanglement Harvesting:**
Whenever `0 ≤ L_AA`, `0 ≤ L_BB`, and `L_AA * L_BB < ‖M‖²`, the harvested two-qubit detector
state `udwDensityMat L_AA L_BB d M` is genuinely entangled (`¬ IsSeparable2Qubit`). -/
theorem udw_harvesting_entangled {L_AA L_BB d : ℝ} {M : ℂ}
    (hAA : 0 ≤ L_AA) (hBB : 0 ≤ L_BB) (hM : L_AA * L_BB < ‖M‖ ^ 2) :
    ¬ IsSeparable2Qubit (udwDensityMat L_AA L_BB d M) :=
  entangled_of_not_ppt (udw_harvesting_not_ppt hAA hBB hM)

end Part4_PPT_UDW_Harvesting

end DotProduct.QuantumInfo
