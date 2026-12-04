import A_Dot_Product_Is_All_You_Need_Final
import QuantumInfo.Basic

/-!
# Bisognano–Wichmann Half-Turn, Unruh Temperature, and Exact `2π`-KMS Analyticity

Formalizes the Rindler-wedge geometry, Wick-rotated normal-plane rotation to wedge reflection
from Paper 1 (`DotProduct.Extension.complexNormalRotation`), the Bisognano–Wichmann half-turn
identity on wedge-supported wavepackets, the exact `2π`-KMS strip analyticity and boundary
relations for two-point and Weyl correlators (bridged to Paper 1's `unitaryShellFeature` /
`unitaryWightmanField` / `directionalBoostUnitary`), Unruh inverse-temperature scaling
`β_U = 2π / a`, and the Planck/Bose–Einstein detailed balance identity on Rindler modes.
-/

namespace DotProduct.QuantumInfo

open MeasureTheory Filter Set Complex LineDeriv
open scoped InnerProductSpace Topology SchwartzMap

/-! ## 1. Rindler Wedge & Complex Boost Geometry -/

section RindlerWedgeGeometry

/-- Right Rindler wedge `W_R(u) = {(t, x) ∈ ℝ^{1,n+1} | |t| < ⟨u, x⟩}` along spatial direction `u`. -/
def RightRindlerWedge {n : ℕ} (u : MassShell.Space (n + 1)) : Set (Spacetime (n + 1)) :=
  {p | |p.1| < inner ℝ u p.2}

/-- Left Rindler wedge `W_L(u) = {(t, x) ∈ ℝ^{1,n+1} | |t| < -⟨u, x⟩}` along spatial direction `u`. -/
def LeftRindlerWedge {n : ℕ} (u : MassShell.Space (n + 1)) : Set (Spacetime (n + 1)) :=
  {p | |p.1| < -inner ℝ u p.2}

/-- Wedge reflection `(t, x) ↦ (-t, x - 2⟨u, x⟩ u)` in the `(t, u)`-plane, preserving all
orthogonal spatial coordinates. -/
noncomputable def wedgeReflection {n : ℕ} (u : MassShell.Space (n + 1))
    (p : Spacetime (n + 1)) : Spacetime (n + 1) :=
  (-p.1, p.2 - (2 * inner ℝ u p.2) • u)

theorem isOpen_rightRindlerWedge {n : ℕ} (u : MassShell.Space (n + 1)) :
    IsOpen (RightRindlerWedge u) := by
  unfold RightRindlerWedge
  exact isOpen_lt (continuous_abs.comp continuous_fst)
    (continuous_const.inner continuous_snd)

theorem isOpen_leftRindlerWedge {n : ℕ} (u : MassShell.Space (n + 1)) :
    IsOpen (LeftRindlerWedge u) := by
  unfold LeftRindlerWedge
  exact isOpen_lt (continuous_abs.comp continuous_fst)
    ((continuous_const.inner continuous_snd).neg)

theorem rightRindlerWedge_disjoint_leftRindlerWedge {n : ℕ} (u : MassShell.Space (n + 1)) :
    Disjoint (RightRindlerWedge u) (LeftRindlerWedge u) := by
  rw [Set.disjoint_left]
  intro p hpR hpL
  have h1 : |p.1| < inner ℝ u p.2 := hpR
  have h2 : |p.1| < -inner ℝ u p.2 := hpL
  linarith [abs_nonneg p.1]

theorem rightRindlerWedge_spacelike {n : ℕ} {u : MassShell.Space (n + 1)} (hu : ‖u‖ = 1)
    {p : Spacetime (n + 1)} (hp : p ∈ RightRindlerWedge u) :
    |p.1| < ‖p.2‖ ∧ DotProduct.minkowskiInner p p < 0 := by
  have hcs : inner ℝ u p.2 ≤ ‖p.2‖ := by
    calc inner ℝ u p.2 ≤ ‖u‖ * ‖p.2‖ := real_inner_le_norm u p.2
      _ = ‖p.2‖ := by rw [hu, one_mul]
  have hlt : |p.1| < ‖p.2‖ := lt_of_lt_of_le hp hcs
  have hsq : p.1 ^ 2 < ‖p.2‖ ^ 2 := by
    rw [← sq_abs p.1]
    exact sq_lt_sq' (by linarith [abs_nonneg p.1]) hlt
  refine ⟨hlt, ?_⟩
  rw [DotProduct.minkowskiInner_self]
  linarith

theorem rightRindlerWedge_compact_gap {n : ℕ} {u : MassShell.Space (n + 1)}
    {K : Set (Spacetime (n + 1))} (hK : IsCompact K) (hKW : K ⊆ RightRindlerWedge u) :
    ∃ δ : ℝ, 0 < δ ∧ ∀ p ∈ K, δ ≤ inner ℝ u p.2 - |p.1| := by
  rcases K.eq_empty_or_nonempty with rfl | hne
  · exact ⟨1, zero_lt_one, fun _ h => False.elim h⟩
  · let g : Spacetime (n + 1) → ℝ := fun p => inner ℝ u p.2 - |p.1|
    have hg : Continuous g := (continuous_const.inner continuous_snd).sub (continuous_abs.comp continuous_fst)
    obtain ⟨p₀, hp₀, hmin⟩ := hK.exists_isMinOn hne hg.continuousOn
    refine ⟨g p₀, sub_pos.mpr (hKW hp₀), fun p hp => hmin hp⟩

@[simp]
theorem wedgeReflection_fst {n : ℕ} (u : MassShell.Space (n + 1)) (p : Spacetime (n + 1)) :
    (wedgeReflection u p).1 = -p.1 := rfl

@[simp]
theorem wedgeReflection_snd {n : ℕ} (u : MassShell.Space (n + 1)) (p : Spacetime (n + 1)) :
    (wedgeReflection u p).2 = p.2 - (2 * inner ℝ u p.2) • u := rfl

theorem wedgeReflection_inner_snd {n : ℕ} {u : MassShell.Space (n + 1)} (hu : ‖u‖ = 1)
    (p : Spacetime (n + 1)) :
    inner ℝ u (wedgeReflection u p).2 = -inner ℝ u p.2 := by
  have huu : inner ℝ u u = 1 := by rw [real_inner_self_eq_norm_sq, hu, one_pow]
  rw [wedgeReflection_snd, inner_sub_right, real_inner_smul_right, huu]
  ring

theorem wedgeReflection_involutive {n : ℕ} {u : MassShell.Space (n + 1)} (hu : ‖u‖ = 1)
    (p : Spacetime (n + 1)) :
    wedgeReflection u (wedgeReflection u p) = p := by
  have h2 := wedgeReflection_inner_snd hu p
  refine Prod.ext (by simp [wedgeReflection]) ?_
  ext i
  simp only [wedgeReflection_snd] at h2 ⊢
  simp [h2]

theorem wedgeReflection_mem_left_iff {n : ℕ} {u : MassShell.Space (n + 1)} (hu : ‖u‖ = 1)
    (p : Spacetime (n + 1)) :
    wedgeReflection u p ∈ LeftRindlerWedge u ↔ p ∈ RightRindlerWedge u := by
  change |(wedgeReflection u p).1| < -inner ℝ u (wedgeReflection u p).2 ↔ |p.1| < inner ℝ u p.2
  rw [wedgeReflection_fst, abs_neg, wedgeReflection_inner_snd hu, neg_neg]

theorem wedgeReflection_mem_right_iff {n : ℕ} {u : MassShell.Space (n + 1)} (hu : ‖u‖ = 1)
    (p : Spacetime (n + 1)) :
    wedgeReflection u p ∈ RightRindlerWedge u ↔ p ∈ LeftRindlerWedge u := by
  change |(wedgeReflection u p).1| < inner ℝ u (wedgeReflection u p).2 ↔ |p.1| < -inner ℝ u p.2
  rw [wedgeReflection_fst, abs_neg, wedgeReflection_inner_snd hu]

theorem wedgeReflection_image_right {n : ℕ} {u : MassShell.Space (n + 1)} (hu : ‖u‖ = 1) :
    wedgeReflection u '' RightRindlerWedge u = LeftRindlerWedge u := by
  ext q
  constructor
  · rintro ⟨p, hp, rfl⟩
    exact (wedgeReflection_mem_left_iff hu p).mpr hp
  · intro hq
    refine ⟨wedgeReflection u q, (wedgeReflection_mem_right_iff hu q).mpr hq,
      wedgeReflection_involutive hu q⟩

theorem wedgeReflection_image_left {n : ℕ} {u : MassShell.Space (n + 1)} (hu : ‖u‖ = 1) :
    wedgeReflection u '' LeftRindlerWedge u = RightRindlerWedge u := by
  ext q
  constructor
  · rintro ⟨p, hp, rfl⟩
    exact (wedgeReflection_mem_right_iff hu p).mpr hp
  · intro hq
    refine ⟨wedgeReflection u q, (wedgeReflection_mem_left_iff hu q).mpr hq,
      wedgeReflection_involutive hu q⟩

theorem wedgeReflection_preserves_minkowski {n : ℕ} {u : MassShell.Space (n + 1)} (hu : ‖u‖ = 1)
    (p q : Spacetime (n + 1)) :
    DotProduct.minkowskiInner (wedgeReflection u p) (wedgeReflection u q) =
      DotProduct.minkowskiInner p q := by
  have huu : inner ℝ u u = 1 := by rw [real_inner_self_eq_norm_sq, hu, one_pow]
  unfold DotProduct.minkowskiInner wedgeReflection
  dsimp only
  rw [inner_sub_left, inner_sub_right, inner_sub_right,
    real_inner_smul_left, real_inner_smul_right, real_inner_smul_right,
    real_inner_smul_left, real_inner_comm p.2 u, huu]
  ring

/-- Rotating Paper 1's `complexNormalRotation` by `π` sends the imaginary-time spacetime point
`(i t, x)` precisely to the complexified wedge reflection `(-i t, x - 2⟨u, x⟩ u)`. -/
theorem complexNormalRotation_pi {n : ℕ} (u : MassShell.Space (n + 1)) (p : Spacetime (n + 1)) :
    DotProduct.Extension.complexNormalRotation u Real.pi ((p.1 : ℂ) * Complex.I) p.2 =
      (((wedgeReflection u p).1 : ℂ) * Complex.I,
        fun j => ((wedgeReflection u p).2 j : ℂ)) := by
  refine Prod.ext ?_ (funext fun j => ?_)
  · simp [DotProduct.Extension.complexNormalRotation, wedgeReflection]
  · change (p.2 j : ℂ) + ((Complex.cos Real.pi - 1) * (inner ℝ u p.2 : ℂ) -
        Complex.sin Real.pi * ((p.1 : ℂ) * Complex.I)) * (u j : ℂ) =
      ((p.2 j - 2 * inner ℝ u p.2 * u j : ℝ) : ℂ)
    rw [Complex.cos_pi, Complex.sin_pi]
    push_cast
    ring

/-- Rotating `complexNormalRotation` by `π + i η` yields the complexified wedge-reflected
directional boost `wedgeReflection u (directionalBoostLorentz u hu η p)`. -/
theorem complexNormalRotation_pi_add_boost {n : ℕ} (u : MassShell.Space (n + 1)) (hu : ‖u‖ = 1)
    (η : ℝ) (p : Spacetime (n + 1)) :
    DotProduct.Extension.complexNormalRotation u (Real.pi + η * Complex.I)
        ((p.1 : ℂ) * Complex.I) p.2 =
      (((wedgeReflection u (DotProduct.directionalBoostLorentz u hu η p)).1 : ℂ) * Complex.I,
        fun j => ((wedgeReflection u (DotProduct.directionalBoostLorentz u hu η p)).2 j : ℂ)) := by
  have huu : inner ℝ u u = 1 := by rw [real_inner_self_eq_norm_sq, hu, one_pow]
  rw [DotProduct.directionalBoostLorentz_apply]
  have hcos : Complex.cos ((Real.pi : ℂ) + (η : ℂ) * Complex.I) = -(Real.cosh η : ℂ) := by
    rw [Complex.cos_add, Complex.cos_pi, Complex.sin_pi, Complex.cos_mul_I, ← Complex.ofReal_cosh]
    ring
  have hsin : Complex.sin ((Real.pi : ℂ) + (η : ℂ) * Complex.I) = -(Real.sinh η : ℂ) * Complex.I := by
    rw [Complex.sin_add, Complex.cos_pi, Complex.sin_pi, Complex.sin_mul_I, ← Complex.ofReal_sinh]
    ring
  have hinner :
      inner ℝ u (DotProduct.MassShell.ambientBoost u η p).2 =
        Real.cosh η * inner ℝ u p.2 + Real.sinh η * p.1 := by
    change inner ℝ u (p.2 + ((Real.cosh η - 1) * inner ℝ u p.2 + Real.sinh η * p.1) • u) = _
    rw [inner_add_right, real_inner_smul_right, huu]
    ring
  have hfst : (DotProduct.MassShell.ambientBoost u η p).1 =
      Real.cosh η * p.1 + Real.sinh η * inner ℝ u p.2 := rfl
  have hsnd : ∀ j, (DotProduct.MassShell.ambientBoost u η p).2 j =
      p.2 j + ((Real.cosh η - 1) * inner ℝ u p.2 + Real.sinh η * p.1) * u j := fun j => by
    change (p.2 + ((Real.cosh η - 1) * inner ℝ u p.2 + Real.sinh η * p.1) • u).ofLp j = _
    simp only [WithLp.ofLp_add, WithLp.ofLp_smul, Pi.add_apply, Pi.smul_apply, smul_eq_mul]
  refine Prod.ext ?_ (funext fun j => ?_)
  · simp only [DotProduct.Extension.complexNormalRotation, hcos, hsin, wedgeReflection_fst, hfst]
    push_cast
    ring
  · simp only [DotProduct.Extension.complexNormalRotation, hcos, hsin, wedgeReflection_snd, hinner]
    change (p.2.ofLp j : ℂ) + ((-(Real.cosh η : ℂ) - 1) * (inner ℝ u p.2 : ℂ) -
        (-(Real.sinh η : ℂ) * Complex.I) * ((p.1 : ℂ) * Complex.I)) * (u.ofLp j : ℂ) =
      (((DotProduct.MassShell.ambientBoost u η p).2 -
          (2 * (Real.cosh η * inner ℝ u p.2 + Real.sinh η * p.1)) • u).ofLp j : ℂ)
    rw [WithLp.ofLp_sub, WithLp.ofLp_smul, Pi.sub_apply, Pi.smul_apply, smul_eq_mul,
      show ((DotProduct.MassShell.ambientBoost u η p).2).ofLp j =
        (DotProduct.MassShell.ambientBoost u η p).2 j from rfl, hsnd j]
    push_cast
    simp only [← Complex.ofReal_cosh, ← Complex.ofReal_sinh]
    linear_combination (Real.sinh η * p.1 * u j) * Complex.I_sq

/-- Full `2π` Euclidean normal-plane rotation returns to the identity `(z, x)`. -/
theorem complexNormalRotation_two_pi {n : ℕ} (u : MassShell.Space (n + 1)) (z : ℂ)
    (x : MassShell.Space (n + 1)) :
    DotProduct.Extension.complexNormalRotation u (2 * Real.pi) z x =
      (z, fun j => (x j : ℂ)) := by
  refine Prod.ext ?_ (funext fun j => ?_)
  · simp [DotProduct.Extension.complexNormalRotation, Complex.cos_two_pi, Complex.sin_two_pi]
  · simp [DotProduct.Extension.complexNormalRotation, Complex.cos_two_pi, Complex.sin_two_pi]

/-- Periodicity of `complexNormalRotation` by `2π` in the complex rotation angle. -/
theorem complexNormalRotation_add_two_pi {n : ℕ} (u : MassShell.Space (n + 1)) (θ z : ℂ)
    (x : MassShell.Space (n + 1)) :
    DotProduct.Extension.complexNormalRotation u (θ + 2 * Real.pi) z x =
      DotProduct.Extension.complexNormalRotation u θ z x := by
  simp only [DotProduct.Extension.complexNormalRotation, Complex.cos_add_two_pi,
    Complex.sin_add_two_pi]

/-- Uniformly accelerated Rindler worldline with proper acceleration `a` along spatial direction
`u`: `x(τ) = (a⁻¹ sinh(a τ), a⁻¹ cosh(a τ) u)`. -/
noncomputable def rindlerWorldline {n : ℕ} (u : MassShell.Space (n + 1)) (a τ : ℝ) :
    Spacetime (n + 1) :=
  (a⁻¹ * Real.sinh (a * τ), (a⁻¹ * Real.cosh (a * τ)) • u)

theorem abs_sinh_lt_cosh (x : ℝ) : |Real.sinh x| < Real.cosh x := by
  have hcs := Real.cosh_sq_sub_sinh_sq x
  nlinarith [sq_abs (Real.sinh x), abs_nonneg (Real.sinh x), Real.cosh_pos x]

theorem abs_sinh_le_cosh (x : ℝ) : |Real.sinh x| ≤ Real.cosh x :=
  (abs_sinh_lt_cosh x).le

theorem rindlerWorldline_mem_wedge {n : ℕ} {u : MassShell.Space (n + 1)} (hu : ‖u‖ = 1)
    {a : ℝ} (ha : 0 < a) (τ : ℝ) :
    rindlerWorldline u a τ ∈ RightRindlerWedge u := by
  have huu : inner ℝ u u = 1 := by rw [real_inner_self_eq_norm_sq, hu, one_pow]
  change |a⁻¹ * Real.sinh (a * τ)| < inner ℝ u ((a⁻¹ * Real.cosh (a * τ)) • u)
  rw [abs_mul, abs_of_pos (inv_pos.mpr ha), real_inner_smul_right, huu, mul_one]
  exact mul_lt_mul_of_pos_left (abs_sinh_lt_cosh (a * τ)) (inv_pos.mpr ha)

theorem rindlerWorldline_boost {n : ℕ} {u : MassShell.Space (n + 1)} (hu : ‖u‖ = 1)
    (a τ₀ τ : ℝ) :
    DotProduct.directionalBoostLorentz u hu (a * τ₀) (rindlerWorldline u a τ) =
      rindlerWorldline u a (τ + τ₀) := by
  have huu : inner ℝ u u = 1 := by rw [real_inner_self_eq_norm_sq, hu, one_pow]
  rw [DotProduct.directionalBoostLorentz_apply]
  unfold rindlerWorldline
  refine Prod.ext ?_ ?_
  · change Real.cosh (a * τ₀) * (a⁻¹ * Real.sinh (a * τ)) +
        Real.sinh (a * τ₀) * inner ℝ u ((a⁻¹ * Real.cosh (a * τ)) • u) =
      a⁻¹ * Real.sinh (a * (τ + τ₀))
    rw [real_inner_smul_right, huu, mul_one, mul_add, Real.sinh_add]
    ring
  · change (a⁻¹ * Real.cosh (a * τ)) • u +
        ((Real.cosh (a * τ₀) - 1) * inner ℝ u ((a⁻¹ * Real.cosh (a * τ)) • u) +
          Real.sinh (a * τ₀) * (a⁻¹ * Real.sinh (a * τ))) • u =
      (a⁻¹ * Real.cosh (a * (τ + τ₀))) • u
    rw [real_inner_smul_right, huu, mul_one, ← add_smul, mul_add, Real.cosh_add]
    congr 1
    ring

theorem directionalBoostLorentz_preserves_rightRindlerWedge {n : ℕ}
    {u : MassShell.Space (n + 1)} (hu : ‖u‖ = 1) (η : ℝ) {p : Spacetime (n + 1)}
    (hp : p ∈ RightRindlerWedge u) :
    DotProduct.directionalBoostLorentz u hu η p ∈ RightRindlerWedge u := by
  have huu : inner ℝ u u = 1 := by rw [real_inner_self_eq_norm_sq, hu, one_pow]
  rw [DotProduct.directionalBoostLorentz_apply]
  change |Real.cosh η * p.1 + Real.sinh η * inner ℝ u p.2| <
    inner ℝ u (p.2 + ((Real.cosh η - 1) * inner ℝ u p.2 + Real.sinh η * p.1) • u)
  rw [inner_add_right, real_inner_smul_right, huu, mul_one]
  have hlin :
      inner ℝ u p.2 + ((Real.cosh η - 1) * inner ℝ u p.2 + Real.sinh η * p.1) =
        Real.cosh η * inner ℝ u p.2 + Real.sinh η * p.1 := by ring
  rw [hlin]
  have hxp : |p.1| < inner ℝ u p.2 := hp
  have h1 : Real.cosh η * p.1 + Real.sinh η * inner ℝ u p.2 <
      Real.cosh η * inner ℝ u p.2 + Real.sinh η * p.1 := by
    have hdiff : (Real.cosh η * inner ℝ u p.2 + Real.sinh η * p.1) -
        (Real.cosh η * p.1 + Real.sinh η * inner ℝ u p.2) =
        (Real.cosh η - Real.sinh η) * (inner ℝ u p.2 - p.1) := by ring
    have hpos1 : 0 < Real.cosh η - Real.sinh η := by linarith [(abs_lt.mp (abs_sinh_lt_cosh η)).2]
    have hpos2 : 0 < inner ℝ u p.2 - p.1 := by linarith [(abs_lt.mp hxp).2]
    linarith [mul_pos hpos1 hpos2]
  have h2 : -(Real.cosh η * inner ℝ u p.2 + Real.sinh η * p.1) <
      Real.cosh η * p.1 + Real.sinh η * inner ℝ u p.2 := by
    have hsum : (Real.cosh η * p.1 + Real.sinh η * inner ℝ u p.2) +
        (Real.cosh η * inner ℝ u p.2 + Real.sinh η * p.1) =
        (Real.cosh η + Real.sinh η) * (inner ℝ u p.2 + p.1) := by ring
    have hpos1 : 0 < Real.cosh η + Real.sinh η := by linarith [(abs_lt.mp (abs_sinh_lt_cosh η)).1]
    have hpos2 : 0 < inner ℝ u p.2 + p.1 := by linarith [(abs_lt.mp hxp).1]
    linarith [mul_pos hpos1 hpos2]
  exact abs_lt.mpr ⟨h2, h1⟩

end RindlerWedgeGeometry

/-! ## 2. Orthogonal Decomposition, Wedge Wavepackets & Bisognano–Wichmann Half-Turn -/

section WedgeWavepackets

/-- Longitudinal spatial coordinate `⟨u, p.2⟩` along unit spatial vector `u`. -/
noncomputable def xPar {n : ℕ} (u : MassShell.Space (n + 1)) (p : Spacetime (n + 1)) : ℝ :=
  inner ℝ u p.2

/-- Transverse spatial projection orthogonal to `u` via `MassShell.align u`. -/
noncomputable def projPerp {n : ℕ} (u : MassShell.Space (n + 1))
    (x : MassShell.Space (n + 1)) : EuclideanSpace ℝ (Fin n) :=
  DotProduct.MassShell.tail ((DotProduct.MassShell.align u).symm x)

/-- Effective transverse mass `m_⊥(k_⊥) = √(‖k_⊥‖² + m²)`. -/
noncomputable def mPerp {n : ℕ} (m : ℝ) (kPerp : EuclideanSpace ℝ (Fin n)) : ℝ :=
  Real.sqrt (‖kPerp‖ ^ 2 + m ^ 2)

/-- Frame-aligned coordinate split `ℝ × ℝ^n ≃ᵐ ℝ^{n+1}`, mapping `(k_∥, k_⊥)` to
`MassShell.align u ((MassShell.split n).symm (k_∥, k_⊥))`. -/
noncomputable def alignSplitEquiv {n : ℕ} (u : MassShell.Space (n + 1)) :
    ℝ × EuclideanSpace ℝ (Fin n) ≃ᵐ MassShell.Space (n + 1) :=
  (DotProduct.MassShell.split n).symm.trans (DotProduct.MassShell.align u).toMeasurableEquiv

theorem mPerp_pos {n : ℕ} {m : ℝ} (hm : 0 < m) (kPerp : EuclideanSpace ℝ (Fin n)) :
    0 < mPerp m kPerp :=
  Real.sqrt_pos.mpr (by positivity)

theorem mPerp_nonneg {n : ℕ} (m : ℝ) (kPerp : EuclideanSpace ℝ (Fin n)) :
    0 ≤ mPerp m kPerp :=
  Real.sqrt_nonneg _

theorem mPerp_ge_mass {n : ℕ} {m : ℝ} (hm : 0 ≤ m) (kPerp : EuclideanSpace ℝ (Fin n)) :
    m ≤ mPerp m kPerp := by
  unfold mPerp
  calc m = Real.sqrt (m ^ 2) := (Real.sqrt_sq hm).symm
    _ ≤ Real.sqrt (‖kPerp‖ ^ 2 + m ^ 2) := Real.sqrt_le_sqrt (by linarith [sq_nonneg ‖kPerp‖])

theorem mPerp_ge_norm {n : ℕ} (m : ℝ) (kPerp : EuclideanSpace ℝ (Fin n)) :
    ‖kPerp‖ ≤ mPerp m kPerp := by
  unfold mPerp
  calc ‖kPerp‖ = Real.sqrt (‖kPerp‖ ^ 2) := (Real.sqrt_sq (norm_nonneg kPerp)).symm
    _ ≤ Real.sqrt (‖kPerp‖ ^ 2 + m ^ 2) := Real.sqrt_le_sqrt (by linarith [sq_nonneg m])

@[simp]
theorem mPerp_neg {n : ℕ} (m : ℝ) (kPerp : EuclideanSpace ℝ (Fin n)) :
    mPerp m (-kPerp) = mPerp m kPerp := by
  simp [mPerp]

theorem mPerp_continuous {n : ℕ} (m : ℝ) :
    Continuous (mPerp (n := n) m) := by
  unfold mPerp
  fun_prop

theorem mPerp_measurable {n : ℕ} (m : ℝ) :
    Measurable (mPerp (n := n) m) :=
  (mPerp_continuous m).measurable

theorem measurePreserving_alignSplitEquiv {n : ℕ} (u : MassShell.Space (n + 1)) :
    MeasurePreserving (alignSplitEquiv u) volume volume :=
  (DotProduct.MassShell.align u).measurePreserving.comp (DotProduct.MassShell.split_volume n).symm

theorem alignSplitEquiv_symm_apply {n : ℕ} {u : MassShell.Space (n + 1)} (hu : ‖u‖ = 1)
    (x : MassShell.Space (n + 1)) :
    (alignSplitEquiv u).symm x = (inner ℝ u x, projPerp u x) := by
  change DotProduct.MassShell.split n ((DotProduct.MassShell.align u).symm x) =
    (inner ℝ u x, DotProduct.MassShell.tail ((DotProduct.MassShell.align u).symm x))
  rw [DotProduct.MassShell.split_apply]
  refine Prod.ext ?_ rfl
  calc ((DotProduct.MassShell.align u).symm x) 0
      = inner ℝ (DotProduct.MassShell.axis n) ((DotProduct.MassShell.align u).symm x) := by
        rw [DotProduct.MassShell.axis, EuclideanSpace.basisFun_inner]
    _ = inner ℝ (DotProduct.MassShell.align u (DotProduct.MassShell.axis n)) x := by
        rw [← (DotProduct.MassShell.align u).inner_map_map,
          (DotProduct.MassShell.align u).apply_symm_apply]
    _ = inner ℝ u x := by rw [DotProduct.MassShell.align_axis u hu]

theorem alignSplitEquiv_apply_decomp {n : ℕ} {u : MassShell.Space (n + 1)} (hu : ‖u‖ = 1)
    (k₁ : ℝ) (kPerp : EuclideanSpace ℝ (Fin n)) :
    alignSplitEquiv u (k₁, kPerp) =
      k₁ • u + DotProduct.MassShell.align u ((DotProduct.MassShell.split n).symm (0, kPerp)) := by
  have hlin : (DotProduct.MassShell.split n).symm (k₁, kPerp) =
      k₁ • DotProduct.MassShell.axis n + (DotProduct.MassShell.split n).symm (0, kPerp) := by
    ext i
    refine Fin.cases ?_ (fun j => ?_) i
    · change (Fin.cons k₁ (WithLp.ofLp kPerp) : Fin (n + 1) → ℝ) 0 =
        k₁ * (DotProduct.MassShell.axis n) 0 +
          (Fin.cons (0 : ℝ) (WithLp.ofLp kPerp) : Fin (n + 1) → ℝ) 0
      simp [DotProduct.MassShell.axis, EuclideanSpace.basisFun_apply]
    · change (Fin.cons k₁ (WithLp.ofLp kPerp) : Fin (n + 1) → ℝ) j.succ =
        k₁ * (DotProduct.MassShell.axis n) j.succ +
          (Fin.cons (0 : ℝ) (WithLp.ofLp kPerp) : Fin (n + 1) → ℝ) j.succ
      simp [DotProduct.MassShell.axis, EuclideanSpace.basisFun_apply]
  change DotProduct.MassShell.align u ((DotProduct.MassShell.split n).symm (k₁, kPerp)) = _
  rw [hlin, map_add, map_smul, DotProduct.MassShell.align_axis u hu]

theorem inner_alignSplitEquiv {n : ℕ} {u : MassShell.Space (n + 1)} (hu : ‖u‖ = 1)
    (x : MassShell.Space (n + 1)) (k₁ : ℝ) (kPerp : EuclideanSpace ℝ (Fin n)) :
    inner ℝ x (alignSplitEquiv u (k₁, kPerp)) =
      inner ℝ u x * k₁ + inner ℝ (projPerp u x) kPerp := by
  let R := DotProduct.MassShell.align u
  let S := DotProduct.MassShell.splitIsometry n
  have h1 : inner ℝ x (alignSplitEquiv u (k₁, kPerp)) =
      inner ℝ (R.symm x) ((DotProduct.MassShell.split n).symm (k₁, kPerp)) := by
    change inner ℝ x (R ((DotProduct.MassShell.split n).symm (k₁, kPerp))) = _
    conv_lhs => rw [← R.apply_symm_apply x]
    exact R.inner_map_map _ _
  have h2 : inner ℝ (R.symm x) ((DotProduct.MassShell.split n).symm (k₁, kPerp)) =
      inner ℝ (S (R.symm x)) (S ((DotProduct.MassShell.split n).symm (k₁, kPerp))) :=
    (S.inner_map_map _ _).symm
  have hSx : S (R.symm x) = WithLp.toLp 2 (inner ℝ u x, projPerp u x) := by
    change WithLp.toLp 2 ((R.symm x) 0, DotProduct.MassShell.tail (R.symm x)) = _
    have hsplit := alignSplitEquiv_symm_apply hu x
    change ((DotProduct.MassShell.split n) (R.symm x)) = (inner ℝ u x, projPerp u x) at hsplit
    rw [DotProduct.MassShell.split_apply] at hsplit
    exact congrArg (WithLp.toLp 2) hsplit
  have hSk : S ((DotProduct.MassShell.split n).symm (k₁, kPerp)) = WithLp.toLp 2 (k₁, kPerp) := by
    change WithLp.toLp 2 (DotProduct.MassShell.split n ((DotProduct.MassShell.split n).symm (k₁, kPerp))) = _
    rw [(DotProduct.MassShell.split n).apply_symm_apply]
  rw [h1, h2, hSx, hSk, WithLp.prod_inner_apply]
  simp [real_inner_comm, mul_comm]

theorem modeDispersion_alignSplitEquiv {n : ℕ} (u : MassShell.Space (n + 1)) (m k₁ : ℝ)
    (kPerp : EuclideanSpace ℝ (Fin n)) :
    DotProduct.modeDispersion m (alignSplitEquiv u (k₁, kPerp)) =
      Real.sqrt (k₁ ^ 2 + mPerp m kPerp ^ 2) := by
  change DotProduct.modeDispersion m
    (DotProduct.MassShell.align u ((DotProduct.MassShell.split n).symm (k₁, kPerp))) = _
  rw [DotProduct.modeDispersion_isometry m (DotProduct.MassShell.align u)]
  unfold DotProduct.modeDispersion mPerp
  have hnorm : ‖(DotProduct.MassShell.split n).symm (k₁, kPerp)‖ ^ 2 = k₁ ^ 2 + ‖kPerp‖ ^ 2 := by
    rw [DotProduct.MassShell.split_norm_sq, (DotProduct.MassShell.split n).apply_symm_apply]
  rw [hnorm, Real.sq_sqrt (by positivity)]
  ring_nf

theorem modeDispersion_alignSplitEquiv_sinh {n : ℕ} (u : MassShell.Space (n + 1))
    {m : ℝ} (hm : 0 < m) (s : ℝ) (kPerp : EuclideanSpace ℝ (Fin n)) :
    DotProduct.modeDispersion m (alignSplitEquiv u (mPerp m kPerp * Real.sinh s, kPerp)) =
      mPerp m kPerp * Real.cosh s := by
  rw [modeDispersion_alignSplitEquiv]
  exact DotProduct.MassShell.shell_sinh (mPerp_pos hm kPerp) s

theorem projPerp_continuous {n : ℕ} (u : MassShell.Space (n + 1)) :
    Continuous (projPerp u) := by
  have heq : projPerp u = fun x : MassShell.Space (n + 1) =>
      ((WithLp.prodContinuousLinearEquiv 2 ℝ ℝ (MassShell.Space n))
        (DotProduct.MassShell.splitIsometry n ((DotProduct.MassShell.align u).symm x))).2 :=
    rfl
  rw [heq]
  exact ((WithLp.prodContinuousLinearEquiv 2 ℝ ℝ (MassShell.Space n)).continuous.snd).comp
    ((DotProduct.MassShell.splitIsometry n).continuous.comp
      (DotProduct.MassShell.align u).symm.continuous)

theorem projPerp_add {n : ℕ} (u : MassShell.Space (n + 1)) (x y : MassShell.Space (n + 1)) :
    projPerp u (x + y) = projPerp u x + projPerp u y := by
  ext i
  simp [projPerp, DotProduct.MassShell.tail]

theorem projPerp_smul {n : ℕ} (u : MassShell.Space (n + 1)) (c : ℝ) (x : MassShell.Space (n + 1)) :
    projPerp u (c • x) = c • projPerp u x := by
  ext i
  simp [projPerp, DotProduct.MassShell.tail]

theorem projPerp_sub {n : ℕ} (u : MassShell.Space (n + 1)) (x y : MassShell.Space (n + 1)) :
    projPerp u (x - y) = projPerp u x - projPerp u y := by
  rw [sub_eq_add_neg, projPerp_add, ← neg_one_smul ℝ y, projPerp_smul, neg_one_smul, ← sub_eq_add_neg]

theorem projPerp_self {n : ℕ} {u : MassShell.Space (n + 1)} (hu : ‖u‖ = 1) :
    projPerp u u = 0 := by
  unfold projPerp
  have h : (DotProduct.MassShell.align u).symm u = DotProduct.MassShell.axis n := by
    apply (DotProduct.MassShell.align u).injective
    rw [(DotProduct.MassShell.align u).apply_symm_apply, DotProduct.MassShell.align_axis u hu]
  rw [h]
  ext i
  simp [DotProduct.MassShell.tail, DotProduct.MassShell.axis, EuclideanSpace.basisFun_apply]

theorem projPerp_wedgeReflection {n : ℕ} {u : MassShell.Space (n + 1)} (hu : ‖u‖ = 1)
    (p : Spacetime (n + 1)) :
    projPerp u (wedgeReflection u p).2 = projPerp u p.2 := by
  rw [wedgeReflection_snd, projPerp_sub, projPerp_smul, projPerp_self hu, smul_zero, sub_zero]

theorem projPerp_ambientBoost {n : ℕ} {u : MassShell.Space (n + 1)} (hu : ‖u‖ = 1)
    (η : ℝ) (p : Spacetime (n + 1)) :
    projPerp u (DotProduct.MassShell.ambientBoost u η p).2 = projPerp u p.2 := by
  change projPerp u (p.2 + ((Real.cosh η - 1) * inner ℝ u p.2 + Real.sinh η * p.1) • u) = _
  rw [projPerp_add, projPerp_smul, projPerp_self hu, smul_zero, add_zero]

/-- Complex-rapidity Rindler-wedge wavepacket transform of a spacetime test `f : ℝ^{1,n+1} → ℝ`
along unit spatial direction `u` (`z ∈ ℂ`, transverse momentum `kPerp : ℝ^n`). -/
noncomputable def wedgeWavepacket {n : ℕ} (u : MassShell.Space (n + 1)) (m : ℝ)
    (f : Spacetime (n + 1) → ℝ) (z : ℂ) (kPerp : EuclideanSpace ℝ (Fin n)) : ℂ :=
  ∫ p : Spacetime (n + 1),
    (f p : ℂ) * Complex.exp (Complex.I *
      ((mPerp m kPerp : ℂ) * ((p.1 : ℂ) * Complex.cosh z - (xPar u p : ℂ) * Complex.sinh z) -
        (inner ℝ kPerp (projPerp u p.2) : ℂ)))

private lemma complex_cosh_add_mul_I (s θ : ℝ) :
    Complex.cosh ((s : ℂ) + (θ : ℂ) * Complex.I) =
      ((Real.cosh s * Real.cos θ : ℝ) : ℂ) + ((Real.sinh s * Real.sin θ : ℝ) : ℂ) * Complex.I := by
  rw [Complex.cosh_add, ← Complex.ofReal_cosh, ← Complex.ofReal_sinh, Complex.cosh_mul_I,
    Complex.sinh_mul_I, ← Complex.ofReal_cos, ← Complex.ofReal_sin]
  push_cast
  ring

private lemma complex_sinh_add_mul_I (s θ : ℝ) :
    Complex.sinh ((s : ℂ) + (θ : ℂ) * Complex.I) =
      ((Real.sinh s * Real.cos θ : ℝ) : ℂ) + ((Real.cosh s * Real.sin θ : ℝ) : ℂ) * Complex.I := by
  rw [Complex.sinh_add, ← Complex.ofReal_cosh, ← Complex.ofReal_sinh, Complex.cosh_mul_I,
    Complex.sinh_mul_I, ← Complex.ofReal_cos, ← Complex.ofReal_sin]
  push_cast
  ring

private lemma complex_cosh_norm_sq_add (s θ : ℝ) :
    ‖Complex.cosh ((s : ℂ) + (θ : ℂ) * Complex.I)‖ ^ 2 +
      ‖Complex.sinh ((s : ℂ) + (θ : ℂ) * Complex.I)‖ ^ 2 =
      Real.cosh s ^ 2 + Real.sinh s ^ 2 := by
  rw [complex_cosh_add_mul_I, complex_sinh_add_mul_I]
  have h1 : ‖((Real.cosh s * Real.cos θ : ℝ) : ℂ) +
      ((Real.sinh s * Real.sin θ : ℝ) : ℂ) * Complex.I‖ ^ 2 =
      (Real.cosh s * Real.cos θ) ^ 2 + (Real.sinh s * Real.sin θ) ^ 2 := by
    rw [← Complex.normSq_eq_norm_sq, Complex.normSq_add_mul_I]
  have h2 : ‖((Real.sinh s * Real.cos θ : ℝ) : ℂ) +
      ((Real.cosh s * Real.sin θ : ℝ) : ℂ) * Complex.I‖ ^ 2 =
      (Real.sinh s * Real.cos θ) ^ 2 + (Real.cosh s * Real.sin θ) ^ 2 := by
    rw [← Complex.normSq_eq_norm_sq, Complex.normSq_add_mul_I]
  rw [h1, h2]
  linear_combination (Real.cosh s ^ 2 + Real.sinh s ^ 2) * Real.sin_sq_add_cos_sq θ

private lemma complex_cosh_norm_sq (z : ℂ) :
    ‖Complex.cosh z‖ ^ 2 + ‖Complex.sinh z‖ ^ 2 = Real.cosh z.re ^ 2 + Real.sinh z.re ^ 2 := by
  simpa only [Complex.re_add_im z] using complex_cosh_norm_sq_add z.re z.im

private lemma norm_cosh_le_sqrt_two (z : ℂ) :
    ‖Complex.cosh z‖ ≤ Real.sqrt 2 * Real.cosh z.re := by
  have hsq : ‖Complex.cosh z‖ ^ 2 ≤ (Real.sqrt 2 * Real.cosh z.re) ^ 2 := by
    have h1 : ‖Complex.cosh z‖ ^ 2 ≤ ‖Complex.cosh z‖ ^ 2 + ‖Complex.sinh z‖ ^ 2 := by
      linarith [sq_nonneg ‖Complex.sinh z‖]
    have h2 : Real.sinh z.re ^ 2 ≤ Real.cosh z.re ^ 2 := by
      linarith [Real.cosh_sq_sub_sinh_sq z.re]
    rw [complex_cosh_norm_sq] at h1
    rw [mul_pow, Real.sq_sqrt (by norm_num)]
    linarith
  exact (sq_le_sq₀ (norm_nonneg _) (by positivity)).mp hsq

private lemma norm_sinh_le_sqrt_two (z : ℂ) :
    ‖Complex.sinh z‖ ≤ Real.sqrt 2 * Real.cosh z.re := by
  have hsq : ‖Complex.sinh z‖ ^ 2 ≤ (Real.sqrt 2 * Real.cosh z.re) ^ 2 := by
    have h1 : ‖Complex.sinh z‖ ^ 2 ≤ ‖Complex.cosh z‖ ^ 2 + ‖Complex.sinh z‖ ^ 2 := by
      linarith [sq_nonneg ‖Complex.cosh z‖]
    have h2 : Real.sinh z.re ^ 2 ≤ Real.cosh z.re ^ 2 := by
      linarith [Real.cosh_sq_sub_sinh_sq z.re]
    rw [complex_cosh_norm_sq] at h1
    rw [mul_pow, Real.sq_sqrt (by norm_num)]
    linarith
  exact (sq_le_sq₀ (norm_nonneg _) (by positivity)).mp hsq

private lemma cosh_le_norm_cosh_add_norm_sinh (z : ℂ) :
    Real.cosh z.re ≤ ‖Complex.cosh z‖ + ‖Complex.sinh z‖ := by
  have hsq : Real.cosh z.re ^ 2 ≤ (‖Complex.cosh z‖ + ‖Complex.sinh z‖) ^ 2 := by
    have h1 : Real.cosh z.re ^ 2 ≤ Real.cosh z.re ^ 2 + Real.sinh z.re ^ 2 := by
      linarith [sq_nonneg (Real.sinh z.re)]
    rw [← complex_cosh_norm_sq] at h1
    nlinarith [norm_nonneg (Complex.cosh z), norm_nonneg (Complex.sinh z)]
  exact (sq_le_sq₀ (Real.cosh_pos z.re).le (by positivity)).mp hsq

private lemma wedgeWavepacket_phase_re {n : ℕ} (u : MassShell.Space (n + 1)) (m : ℝ)
    (p : Spacetime (n + 1)) (z : ℂ) (kPerp : EuclideanSpace ℝ (Fin n)) :
    (Complex.I * ((mPerp m kPerp : ℂ) * ((p.1 : ℂ) * Complex.cosh z - (xPar u p : ℂ) * Complex.sinh z) -
        (inner ℝ kPerp (projPerp u p.2) : ℂ))).re =
      mPerp m kPerp * (xPar u p * Real.cosh z.re - p.1 * Real.sinh z.re) * Real.sin z.im := by
  have hz : z = (z.re : ℂ) + (z.im : ℂ) * Complex.I := (Complex.re_add_im z).symm
  conv_lhs => rw [hz, complex_cosh_add_mul_I, complex_sinh_add_mul_I]
  simp only [Complex.mul_re, Complex.mul_im, Complex.sub_re, Complex.sub_im, Complex.add_re,
    Complex.add_im, Complex.ofReal_re, Complex.ofReal_im, Complex.I_re, Complex.I_im]
  ring

theorem wedgeWavepacket_integrand_norm_eq {n : ℕ} (u : MassShell.Space (n + 1)) (m : ℝ)
    (f : Spacetime (n + 1) → ℝ) (z : ℂ) (kPerp : EuclideanSpace ℝ (Fin n))
    (p : Spacetime (n + 1)) :
    ‖(f p : ℂ) * Complex.exp (Complex.I *
      ((mPerp m kPerp : ℂ) * ((p.1 : ℂ) * Complex.cosh z - (xPar u p : ℂ) * Complex.sinh z) -
        (inner ℝ kPerp (projPerp u p.2) : ℂ)))‖ =
      |f p| * Real.exp (mPerp m kPerp * (xPar u p * Real.cosh z.re - p.1 * Real.sinh z.re) *
        Real.sin z.im) := by
  rw [norm_mul, Complex.norm_real, Real.norm_eq_abs, Complex.norm_exp,
    wedgeWavepacket_phase_re]

theorem wedgeWavepacket_strip_damping_pointwise {n : ℕ} (u : MassShell.Space (n + 1)) (m : ℝ)
    {p : Spacetime (n + 1)} (hp : p ∈ RightRindlerWedge u)
    {z : ℂ} (hz : z.im ∈ Set.Icc (-Real.pi) 0) (kPerp : EuclideanSpace ℝ (Fin n)) :
    ‖Complex.exp (Complex.I *
      ((mPerp m kPerp : ℂ) * ((p.1 : ℂ) * Complex.cosh z - (xPar u p : ℂ) * Complex.sinh z) -
        (inner ℝ kPerp (projPerp u p.2) : ℂ)))‖ ≤
      Real.exp (mPerp m kPerp * (xPar u p - |p.1|) * Real.cosh z.re * Real.sin z.im) ∧
    Real.exp (mPerp m kPerp * (xPar u p - |p.1|) * Real.cosh z.re * Real.sin z.im) ≤ 1 := by
  rw [Complex.norm_exp, wedgeWavepacket_phase_re]
  have hsin_nonpos : Real.sin z.im ≤ 0 := by
    have hneg := Real.sin_nonneg_of_nonneg_of_le_pi (neg_nonneg.mpr hz.2) (by linarith [hz.1])
    simpa only [Real.sin_neg, neg_nonneg] using hneg
  have hcosh_diff : (xPar u p - |p.1|) * Real.cosh z.re ≤
      xPar u p * Real.cosh z.re - p.1 * Real.sinh z.re := by
    have h1 : p.1 * Real.sinh z.re ≤ |p.1| * Real.cosh z.re := by
      calc p.1 * Real.sinh z.re ≤ |p.1 * Real.sinh z.re| := le_abs_self _
        _ = |p.1| * |Real.sinh z.re| := abs_mul _ _
        _ ≤ |p.1| * Real.cosh z.re :=
          mul_le_mul_of_nonneg_left (abs_sinh_le_cosh z.re) (abs_nonneg p.1)
    linarith
  have hm_nonneg : 0 ≤ mPerp m kPerp := mPerp_nonneg m kPerp
  have hexp_le : mPerp m kPerp * (xPar u p * Real.cosh z.re - p.1 * Real.sinh z.re) * Real.sin z.im ≤
      mPerp m kPerp * (xPar u p - |p.1|) * Real.cosh z.re * Real.sin z.im := by
    have hmul := mul_le_mul_of_nonneg_left hcosh_diff hm_nonneg
    have hmul2 := mul_le_mul_of_nonpos_right hmul hsin_nonpos
    linarith
  have hgap_nonneg : 0 ≤ xPar u p - |p.1| := sub_nonneg.mpr (le_of_lt hp)
  have hexp_nonpos : mPerp m kPerp * (xPar u p - |p.1|) * Real.cosh z.re * Real.sin z.im ≤ 0 := by
    refine mul_nonpos_of_nonneg_of_nonpos ?_ hsin_nonpos
    exact mul_nonneg (mul_nonneg hm_nonneg hgap_nonneg) (Real.cosh_pos z.re).le
  exact ⟨Real.exp_le_exp.mpr hexp_le, Real.exp_le_one_iff.mpr hexp_nonpos⟩

theorem wedgeWavepacket_strip_damping {n : ℕ} (u : MassShell.Space (n + 1)) (m : ℝ)
    {f : Spacetime (n + 1) → ℝ} (hf_cont : Continuous f) (hf_cs : HasCompactSupport f)
    (hf_w : tsupport f ⊆ RightRindlerWedge u) :
    ∃ δ : ℝ, 0 < δ ∧ ∀ {z : ℂ}, z.im ∈ Set.Icc (-Real.pi) 0 →
      ∀ kPerp : EuclideanSpace ℝ (Fin n),
        ‖wedgeWavepacket u m f z kPerp‖ ≤
          Real.exp (mPerp m kPerp * δ * Real.cosh z.re * Real.sin z.im) *
            ∫ p : Spacetime (n + 1), |f p| := by
  obtain ⟨δ, hδ, hgap⟩ := rightRindlerWedge_compact_gap hf_cs.isCompact hf_w
  refine ⟨δ, hδ, fun {z} hz kPerp => ?_⟩
  let g : Spacetime (n + 1) → ℂ := fun p =>
    (f p : ℂ) * Complex.exp (Complex.I *
      ((mPerp m kPerp : ℂ) * ((p.1 : ℂ) * Complex.cosh z - (xPar u p : ℂ) * Complex.sinh z) -
        (inner ℝ kPerp (projPerp u p.2) : ℂ)))
  let C := Real.exp (mPerp m kPerp * δ * Real.cosh z.re * Real.sin z.im)
  have hC_nn : 0 ≤ C := (Real.exp_pos _).le
  have hsin_nonpos : Real.sin z.im ≤ 0 := by
    have hneg := Real.sin_nonneg_of_nonneg_of_le_pi (neg_nonneg.mpr hz.2) (by linarith [hz.1])
    simpa only [Real.sin_neg, neg_nonneg] using hneg
  have hbound : ∀ p : Spacetime (n + 1), ‖g p‖ ≤ C * |f p| := by
    intro p
    by_cases hp : f p = 0
    · simp [g, hp]
    · have hp_mem : p ∈ tsupport f := subset_tsupport f hp
      have hpW : p ∈ RightRindlerWedge u := hf_w hp_mem
      have hd := (wedgeWavepacket_strip_damping_pointwise u m hpW hz kPerp).1
      have hexp_gap : mPerp m kPerp * (xPar u p - |p.1|) * Real.cosh z.re * Real.sin z.im ≤
          mPerp m kPerp * δ * Real.cosh z.re * Real.sin z.im := by
        have h1 : mPerp m kPerp * δ * Real.cosh z.re ≤
            mPerp m kPerp * (xPar u p - |p.1|) * Real.cosh z.re := by
          have h2 : δ ≤ xPar u p - |p.1| := hgap p hp_mem
          have h3 := mul_le_mul_of_nonneg_left h2 (mPerp_nonneg m kPerp)
          exact mul_le_mul_of_nonneg_right h3 (Real.cosh_pos z.re).le
        exact mul_le_mul_of_nonpos_right h1 hsin_nonpos
      have hd2 : ‖Complex.exp _‖ ≤ C := hd.trans (Real.exp_le_exp.mpr hexp_gap)
      calc ‖g p‖ = |f p| * ‖Complex.exp _‖ := by
            simp [g, Complex.norm_real, Real.norm_eq_abs]
        _ ≤ |f p| * C := mul_le_mul_of_nonneg_left hd2 (abs_nonneg _)
        _ = C * |f p| := mul_comm _ _
  have hint_abs : Integrable (fun p : Spacetime (n + 1) => |f p|) :=
    (continuous_abs.comp hf_cont).integrable_of_hasCompactSupport hf_cs.abs
  have hint_g : Integrable g := by
    refine (hint_abs.const_mul C).mono' ?_ (ae_of_all _ fun p => by simpa [Real.norm_of_nonneg (norm_nonneg _)] using hbound p)
    have hcont_g : Continuous g := by
      unfold g xPar
      have hp : Continuous (projPerp u) := projPerp_continuous u
      refine (Complex.continuous_ofReal.comp hf_cont).mul (Complex.continuous_exp.comp ?_)
      fun_prop
    exact hcont_g.aestronglyMeasurable
  calc ‖wedgeWavepacket u m f z kPerp‖ = ‖∫ p, g p‖ := rfl
    _ ≤ ∫ p, ‖g p‖ := norm_integral_le_integral_norm g
    _ ≤ ∫ p, C * |f p| := integral_mono hint_g.norm (hint_abs.const_mul C) hbound
    _ = C * ∫ p, |f p| := integral_const_mul C _

theorem wedgeWavepacket_norm_le_on_strip {n : ℕ} (u : MassShell.Space (n + 1)) (m : ℝ)
    {f : Spacetime (n + 1) → ℝ} (hf_cont : Continuous f) (hf_cs : HasCompactSupport f)
    (hf_w : tsupport f ⊆ RightRindlerWedge u)
    {z : ℂ} (hz : z.im ∈ Set.Icc (-Real.pi) 0) (kPerp : EuclideanSpace ℝ (Fin n)) :
    ‖wedgeWavepacket u m f z kPerp‖ ≤ ∫ p : Spacetime (n + 1), |f p| := by
  obtain ⟨δ, hδ, hbound⟩ := wedgeWavepacket_strip_damping u m hf_cont hf_cs hf_w
  have hsin_nonpos : Real.sin z.im ≤ 0 := by
    have hneg := Real.sin_nonneg_of_nonneg_of_le_pi (neg_nonneg.mpr hz.2) (by linarith [hz.1])
    simpa only [Real.sin_neg, neg_nonneg] using hneg
  have hexp_le : Real.exp (mPerp m kPerp * δ * Real.cosh z.re * Real.sin z.im) ≤ 1 := by
    rw [Real.exp_le_one_iff]
    refine mul_nonpos_of_nonneg_of_nonpos ?_ hsin_nonpos
    exact mul_nonneg (mul_nonneg (mPerp_nonneg m kPerp) hδ.le) (Real.cosh_pos z.re).le
  have hint_nn : 0 ≤ ∫ p : Spacetime (n + 1), |f p| := integral_nonneg fun p => abs_nonneg _
  exact (hbound hz kPerp).trans (mul_le_of_le_one_left hint_nn hexp_le)

private lemma wedgeWavepacket_integrand_continuous {n : ℕ} (u : MassShell.Space (n + 1)) (m : ℝ)
    {f : Spacetime (n + 1) → ℝ} (hf_cont : Continuous f) (z : ℂ)
    (kPerp : EuclideanSpace ℝ (Fin n)) :
    Continuous (fun p : Spacetime (n + 1) =>
      (f p : ℂ) * Complex.exp (Complex.I *
        ((mPerp m kPerp : ℂ) * ((p.1 : ℂ) * Complex.cosh z - (xPar u p : ℂ) * Complex.sinh z) -
          (inner ℝ kPerp (projPerp u p.2) : ℂ)))) := by
  unfold xPar
  have hp : Continuous (projPerp u) := projPerp_continuous u
  refine (Complex.continuous_ofReal.comp hf_cont).mul (Complex.continuous_exp.comp ?_)
  fun_prop

private lemma wedgeWavepacket_integrand_integrable {n : ℕ} (u : MassShell.Space (n + 1)) (m : ℝ)
    {f : Spacetime (n + 1) → ℝ} (hf_cont : Continuous f) (hf_cs : HasCompactSupport f)
    (z : ℂ) (kPerp : EuclideanSpace ℝ (Fin n)) :
    Integrable (fun p : Spacetime (n + 1) =>
      (f p : ℂ) * Complex.exp (Complex.I *
        ((mPerp m kPerp : ℂ) * ((p.1 : ℂ) * Complex.cosh z - (xPar u p : ℂ) * Complex.sinh z) -
          (inner ℝ kPerp (projPerp u p.2) : ℂ)))) := by
  refine (wedgeWavepacket_integrand_continuous u m hf_cont z kPerp).integrable_of_hasCompactSupport ?_
  exact (hf_cs.comp_left Complex.ofReal_zero).mul_right

/-- Complex derivative of `wedgeWavepacket u m f z kPerp` with respect to `z : ℂ`:
`I * m_⊥ * (sinh z * wedgeWavepacket (p ↦ p.1 * f p) - cosh z * wedgeWavepacket (p ↦ xPar u p * f p))`. -/
theorem wedgeWavepacket_hasDerivAt {n : ℕ} (u : MassShell.Space (n + 1)) (m : ℝ)
    {f : Spacetime (n + 1) → ℝ} (hf_cont : Continuous f) (hf_cs : HasCompactSupport f)
    (z₀ : ℂ) (kPerp : EuclideanSpace ℝ (Fin n)) :
    HasDerivAt (fun z => wedgeWavepacket u m f z kPerp)
      (Complex.I * (mPerp m kPerp : ℂ) *
        (Complex.sinh z₀ * wedgeWavepacket u m (fun p => p.1 * f p) z₀ kPerp -
         Complex.cosh z₀ * wedgeWavepacket u m (fun p => xPar u p * f p) z₀ kPerp))
      z₀ := by
  let F : ℂ → Spacetime (n + 1) → ℂ := fun z p =>
    (f p : ℂ) * Complex.exp (Complex.I *
      ((mPerp m kPerp : ℂ) * ((p.1 : ℂ) * Complex.cosh z - (xPar u p : ℂ) * Complex.sinh z) -
        (inner ℝ kPerp (projPerp u p.2) : ℂ)))
  let F' : ℂ → Spacetime (n + 1) → ℂ := fun z p =>
    Complex.I * (mPerp m kPerp : ℂ) *
      ((p.1 : ℂ) * Complex.sinh z - (xPar u p : ℂ) * Complex.cosh z) * F z p
  obtain ⟨R, hR⟩ := hf_cs.isBounded.subset_closedBall (0 : Spacetime (n + 1))
  let M_p : ℝ := max R 0
  have hsupp_ball : ∀ p : Spacetime (n + 1), f p ≠ 0 → ‖p‖ ≤ M_p := fun p hp => by
    have hmem := hR (subset_tsupport f hp)
    rw [Metric.mem_closedBall, dist_zero_right] at hmem
    exact hmem.trans (le_max_left _ _)
  let C_ball : ℝ := Real.exp (mPerp m kPerp * (‖u‖ + 1) * M_p * Real.exp (‖z₀‖ + 1))
  let bound : Spacetime (n + 1) → ℝ := fun p =>
    mPerp m kPerp * (|p.1| + |xPar u p|) * Real.exp (‖z₀‖ + 1) * C_ball * |f p|
  have hbound_cont : Continuous bound := by
    unfold bound xPar
    fun_prop
  have hbound_cs : HasCompactSupport bound := by
    refine HasCompactSupport.of_support_subset_isCompact hf_cs.isCompact fun p hp => ?_
    by_contra hnot
    have hf0 : f p = 0 := by
      by_contra hne
      exact hnot (subset_tsupport f hne)
    simp [bound, hf0] at hp
  have hbound_int : Integrable bound := hbound_cont.integrable_of_hasCompactSupport hbound_cs
  have hF_meas : ∀ z, AEStronglyMeasurable (F z) volume := fun z =>
    (wedgeWavepacket_integrand_continuous u m hf_cont z kPerp).aestronglyMeasurable
  have hF_int : Integrable (F z₀) volume :=
    wedgeWavepacket_integrand_integrable u m hf_cont hf_cs z₀ kPerp
  have hF'_meas : AEStronglyMeasurable (F' z₀) volume := by
    have h1 : Continuous (fun p : Spacetime (n + 1) =>
        Complex.I * (mPerp m kPerp : ℂ) *
          ((p.1 : ℂ) * Complex.sinh z₀ - (xPar u p : ℂ) * Complex.cosh z₀)) := by
      unfold xPar; fun_prop
    exact (h1.mul (wedgeWavepacket_integrand_continuous u m hf_cont z₀ kPerp)).aestronglyMeasurable
  have hcosh_ball : ∀ z ∈ Metric.ball z₀ 1,
      ‖Complex.cosh z‖ ≤ Real.exp (‖z₀‖ + 1) ∧ ‖Complex.sinh z‖ ≤ Real.exp (‖z₀‖ + 1) := by
    intro z hz
    have hzn : ‖z‖ ≤ ‖z₀‖ + 1 := by
      have hzlt : ‖z - z₀‖ < 1 := by simpa [Metric.mem_ball, dist_eq_norm] using hz
      calc ‖z‖ = ‖(z - z₀) + z₀‖ := by rw [sub_add_cancel]
        _ ≤ ‖z - z₀‖ + ‖z₀‖ := norm_add_le _ _
        _ ≤ 1 + ‖z₀‖ := by linarith
        _ = ‖z₀‖ + 1 := add_comm _ _
    have hc : ‖Complex.cosh z‖ ≤ Real.exp ‖z‖ := by
      change ‖(Complex.exp z + Complex.exp (-z)) / 2‖ ≤ Real.exp ‖z‖
      calc ‖(Complex.exp z + Complex.exp (-z)) / 2‖
          ≤ (‖Complex.exp z‖ + ‖Complex.exp (-z)‖) / 2 := by
            rw [norm_div, Complex.norm_ofNat]
            exact div_le_div_of_nonneg_right (norm_add_le _ _) (by norm_num)
        _ = (Real.exp z.re + Real.exp (-z.re)) / 2 := by simp [Complex.norm_exp]
        _ ≤ (Real.exp ‖z‖ + Real.exp ‖z‖) / 2 := by
            have ha := Complex.abs_re_le_norm z
            gcongr
            · exact (abs_le.mp ha).2
            · linarith [(abs_le.mp ha).1]
        _ = Real.exp ‖z‖ := by ring
    have hs : ‖Complex.sinh z‖ ≤ Real.exp ‖z‖ := by
      change ‖(Complex.exp z - Complex.exp (-z)) / 2‖ ≤ Real.exp ‖z‖
      calc ‖(Complex.exp z - Complex.exp (-z)) / 2‖
          ≤ (‖Complex.exp z‖ + ‖Complex.exp (-z)‖) / 2 := by
            rw [norm_div, Complex.norm_ofNat]
            exact div_le_div_of_nonneg_right (norm_sub_le _ _) (by norm_num)
        _ = (Real.exp z.re + Real.exp (-z.re)) / 2 := by simp [Complex.norm_exp]
        _ ≤ (Real.exp ‖z‖ + Real.exp ‖z‖) / 2 := by
            have ha := Complex.abs_re_le_norm z
            gcongr
            · exact (abs_le.mp ha).2
            · linarith [(abs_le.mp ha).1]
        _ = Real.exp ‖z‖ := by ring
    exact ⟨hc.trans (Real.exp_le_exp.mpr hzn), hs.trans (Real.exp_le_exp.mpr hzn)⟩
  have hF'_le : ∀ p : Spacetime (n + 1), ∀ z ∈ Metric.ball z₀ 1, ‖F' z p‖ ≤ bound p := by
    intro p z hz
    by_cases hp : f p = 0
    · simp [F', F, bound, hp]
    · obtain ⟨hc, hs⟩ := hcosh_ball z hz
      have hp_norm : ‖p‖ ≤ M_p := hsupp_ball p hp
      have hp1 : |p.1| ≤ M_p := (norm_fst_le p).trans hp_norm
      have hp2 : ‖p.2‖ ≤ M_p := (norm_snd_le p).trans hp_norm
      have hxpar : |xPar u p| ≤ ‖u‖ * M_p := by
        calc |inner ℝ u p.2| ≤ ‖u‖ * ‖p.2‖ := abs_real_inner_le_norm u p.2
          _ ≤ ‖u‖ * M_p := mul_le_mul_of_nonneg_left hp2 (norm_nonneg u)
      have hFz : ‖F z p‖ ≤ C_ball * |f p| := by
        have hexp_re :
            (Complex.I * ((mPerp m kPerp : ℂ) * ((p.1 : ℂ) * Complex.cosh z -
              (xPar u p : ℂ) * Complex.sinh z) -
              (inner ℝ kPerp (projPerp u p.2) : ℂ))).re ≤
              mPerp m kPerp * (‖u‖ + 1) * M_p * Real.exp (‖z₀‖ + 1) := by
          have heq : (Complex.I * ((mPerp m kPerp : ℂ) * ((p.1 : ℂ) * Complex.cosh z -
              (xPar u p : ℂ) * Complex.sinh z) -
              (inner ℝ kPerp (projPerp u p.2) : ℂ))).re =
              -(mPerp m kPerp * (p.1 * (Complex.cosh z).im - xPar u p * (Complex.sinh z).im)) := by
            simp [Complex.mul_re, Complex.mul_im]
          have habs_sub : |p.1 * (Complex.cosh z).im - xPar u p * (Complex.sinh z).im| ≤
              |p.1| * |(Complex.cosh z).im| + |xPar u p| * |(Complex.sinh z).im| := by
            calc |p.1 * (Complex.cosh z).im - xPar u p * (Complex.sinh z).im|
                ≤ |p.1 * (Complex.cosh z).im| + |xPar u p * (Complex.sinh z).im| := abs_sub _ _
              _ = |p.1| * |(Complex.cosh z).im| + |xPar u p| * |(Complex.sinh z).im| := by
                  rw [abs_mul, abs_mul]
          have hcos_im : |(Complex.cosh z).im| ≤ Real.exp (‖z₀‖ + 1) :=
            (Complex.abs_im_le_norm _).trans hc
          have hsin_im : |(Complex.sinh z).im| ≤ Real.exp (‖z₀‖ + 1) :=
            (Complex.abs_im_le_norm _).trans hs
          have hm_nn : 0 ≤ mPerp m kPerp := mPerp_nonneg m kPerp
          rw [heq]
          calc -(mPerp m kPerp * (p.1 * (Complex.cosh z).im - xPar u p * (Complex.sinh z).im))
              ≤ |-(mPerp m kPerp * (p.1 * (Complex.cosh z).im - xPar u p * (Complex.sinh z).im))| :=
                le_abs_self _
            _ = mPerp m kPerp * |p.1 * (Complex.cosh z).im - xPar u p * (Complex.sinh z).im| := by
                rw [abs_neg, abs_mul, abs_of_nonneg hm_nn]
            _ ≤ mPerp m kPerp * (|p.1| * |(Complex.cosh z).im| + |xPar u p| * |(Complex.sinh z).im|) :=
                mul_le_mul_of_nonneg_left habs_sub hm_nn
            _ ≤ mPerp m kPerp * (M_p * Real.exp (‖z₀‖ + 1) + ‖u‖ * M_p * Real.exp (‖z₀‖ + 1)) :=
                mul_le_mul_of_nonneg_left (add_le_add
                  (mul_le_mul hp1 hcos_im (abs_nonneg _) (by linarith [abs_nonneg p.1]))
                  (mul_le_mul hxpar hsin_im (abs_nonneg _) (by positivity))) hm_nn
            _ = mPerp m kPerp * (‖u‖ + 1) * M_p * Real.exp (‖z₀‖ + 1) := by ring
        calc ‖F z p‖ = |f p| * ‖Complex.exp (Complex.I *
                ((mPerp m kPerp : ℂ) * ((p.1 : ℂ) * Complex.cosh z - (xPar u p : ℂ) * Complex.sinh z) -
                  (inner ℝ kPerp (projPerp u p.2) : ℂ)))‖ := by
              simp [F, Complex.norm_real, Real.norm_eq_abs]
          _ ≤ |f p| * C_ball := by
              rw [Complex.norm_exp]
              exact mul_le_mul_of_nonneg_left (Real.exp_le_exp.mpr hexp_re) (abs_nonneg _)
          _ = C_ball * |f p| := mul_comm _ _
      have hpref : ‖Complex.I * (mPerp m kPerp : ℂ) *
          ((p.1 : ℂ) * Complex.sinh z - (xPar u p : ℂ) * Complex.cosh z)‖ ≤
          mPerp m kPerp * (|p.1| + |xPar u p|) * Real.exp (‖z₀‖ + 1) := by
        rw [norm_mul, norm_mul, Complex.norm_I, one_mul, Complex.norm_real,
          Real.norm_of_nonneg (mPerp_nonneg m kPerp)]
        have hsub : ‖(p.1 : ℂ) * Complex.sinh z - (xPar u p : ℂ) * Complex.cosh z‖ ≤
            (|p.1| + |xPar u p|) * Real.exp (‖z₀‖ + 1) := by
          calc ‖(p.1 : ℂ) * Complex.sinh z - (xPar u p : ℂ) * Complex.cosh z‖
              ≤ ‖(p.1 : ℂ) * Complex.sinh z‖ + ‖(xPar u p : ℂ) * Complex.cosh z‖ := norm_sub_le _ _
            _ = |p.1| * ‖Complex.sinh z‖ + |xPar u p| * ‖Complex.cosh z‖ := by
                simp [Complex.norm_real, Real.norm_eq_abs]
            _ ≤ |p.1| * Real.exp (‖z₀‖ + 1) + |xPar u p| * Real.exp (‖z₀‖ + 1) := by gcongr
            _ = (|p.1| + |xPar u p|) * Real.exp (‖z₀‖ + 1) := by ring
        calc mPerp m kPerp * ‖(p.1 : ℂ) * Complex.sinh z - (xPar u p : ℂ) * Complex.cosh z‖
            ≤ mPerp m kPerp * ((|p.1| + |xPar u p|) * Real.exp (‖z₀‖ + 1)) :=
              mul_le_mul_of_nonneg_left hsub (mPerp_nonneg m kPerp)
          _ = mPerp m kPerp * (|p.1| + |xPar u p|) * Real.exp (‖z₀‖ + 1) := by ring
      have hpref_nn : 0 ≤ mPerp m kPerp * (|p.1| + |xPar u p|) * Real.exp (‖z₀‖ + 1) :=
        mul_nonneg (mul_nonneg (mPerp_nonneg m kPerp) (by positivity)) (Real.exp_pos _).le
      calc ‖F' z p‖ = ‖Complex.I * (mPerp m kPerp : ℂ) *
              ((p.1 : ℂ) * Complex.sinh z - (xPar u p : ℂ) * Complex.cosh z)‖ * ‖F z p‖ :=
            norm_mul _ _
        _ ≤ (mPerp m kPerp * (|p.1| + |xPar u p|) * Real.exp (‖z₀‖ + 1)) * (C_ball * |f p|) :=
            mul_le_mul hpref hFz (norm_nonneg _) hpref_nn
        _ = bound p := by dsimp [bound]; ring
  have hderiv : ∀ p : Spacetime (n + 1), ∀ z ∈ Metric.ball z₀ 1,
      HasDerivAt (fun w => F w p) (F' z p) z := by
    intro p z _
    have hcosh_d : HasDerivAt Complex.cosh (Complex.sinh z) z := Complex.hasDerivAt_cosh z
    have hsinh_d : HasDerivAt Complex.sinh (Complex.cosh z) z := Complex.hasDerivAt_sinh z
    have hlin_d : HasDerivAt (fun w : ℂ => Complex.I *
        ((mPerp m kPerp : ℂ) * ((p.1 : ℂ) * Complex.cosh w - (xPar u p : ℂ) * Complex.sinh w) -
          (inner ℝ kPerp (projPerp u p.2) : ℂ)))
        (Complex.I * ((mPerp m kPerp : ℂ) * ((p.1 : ℂ) * Complex.sinh z - (xPar u p : ℂ) * Complex.cosh z)))
        z := by
      have h1 := ((hcosh_d.const_mul (p.1 : ℂ)).sub (hsinh_d.const_mul (xPar u p : ℂ))).const_mul
        (mPerp m kPerp : ℂ)
      exact (h1.sub_const _).const_mul Complex.I
    have hexp_d := (Complex.hasDerivAt_exp _).comp z hlin_d
    have hmul_d := hexp_d.const_mul (f p : ℂ)
    convert hmul_d using 1
    dsimp [F', F]
    ring
  have hres := (hasDerivAt_integral_of_dominated_loc_of_deriv_le
    (Metric.isOpen_ball.mem_nhds (Metric.mem_ball_self zero_lt_one))
    (Eventually.of_forall hF_meas) hF_int hF'_meas
    (ae_of_all _ hF'_le) hbound_int (ae_of_all _ hderiv)).2
  have hint1 : Integrable (fun p : Spacetime (n + 1) =>
      ((p.1 * f p : ℝ) : ℂ) * Complex.exp (Complex.I *
        ((mPerp m kPerp : ℂ) * ((p.1 : ℂ) * Complex.cosh z₀ - (xPar u p : ℂ) * Complex.sinh z₀) -
          (inner ℝ kPerp (projPerp u p.2) : ℂ)))) :=
    wedgeWavepacket_integrand_integrable u m (continuous_fst.mul hf_cont) hf_cs.mul_left z₀ kPerp
  have hint2 : Integrable (fun p : Spacetime (n + 1) =>
      ((xPar u p * f p : ℝ) : ℂ) * Complex.exp (Complex.I *
        ((mPerp m kPerp : ℂ) * ((p.1 : ℂ) * Complex.cosh z₀ - (xPar u p : ℂ) * Complex.sinh z₀) -
          (inner ℝ kPerp (projPerp u p.2) : ℂ)))) := by
    have hc2 : Continuous (fun p : Spacetime (n + 1) => xPar u p * f p) := by
      unfold xPar; exact (continuous_const.inner continuous_snd).mul hf_cont
    exact wedgeWavepacket_integrand_integrable u m hc2 hf_cs.mul_left z₀ kPerp
  have h1c := hint1.const_mul (Complex.I * (mPerp m kPerp : ℂ) * Complex.sinh z₀)
  have h2c := hint2.const_mul (Complex.I * (mPerp m kPerp : ℂ) * Complex.cosh z₀)
  have heq_fn : (fun p : Spacetime (n + 1) => F' z₀ p) =
      fun p =>
        (Complex.I * (mPerp m kPerp : ℂ) * Complex.sinh z₀) *
          (((p.1 * f p : ℝ) : ℂ) * Complex.exp (Complex.I *
            ((mPerp m kPerp : ℂ) * ((p.1 : ℂ) * Complex.cosh z₀ - (xPar u p : ℂ) * Complex.sinh z₀) -
              (inner ℝ kPerp (projPerp u p.2) : ℂ)))) -
        (Complex.I * (mPerp m kPerp : ℂ) * Complex.cosh z₀) *
          (((xPar u p * f p : ℝ) : ℂ) * Complex.exp (Complex.I *
            ((mPerp m kPerp : ℂ) * ((p.1 : ℂ) * Complex.cosh z₀ - (xPar u p : ℂ) * Complex.sinh z₀) -
              (inner ℝ kPerp (projPerp u p.2) : ℂ)))) := by
    funext p
    dsimp [F', F]
    push_cast
    ring
  refine hres.congr_deriv ?_
  rw [heq_fn, integral_sub h1c h2c, integral_const_mul, integral_const_mul]
  unfold wedgeWavepacket
  ring

theorem wedgeWavepacket_differentiable {n : ℕ} (u : MassShell.Space (n + 1)) (m : ℝ)
    {f : Spacetime (n + 1) → ℝ} (hf_cont : Continuous f) (hf_cs : HasCompactSupport f)
    (kPerp : EuclideanSpace ℝ (Fin n)) :
    Differentiable ℂ (fun z => wedgeWavepacket u m f z kPerp) :=
  fun z => (wedgeWavepacket_hasDerivAt u m hf_cont hf_cs z kPerp).differentiableAt

theorem wedgeWavepacket_differentiableOn_strip {n : ℕ} (u : MassShell.Space (n + 1)) (m : ℝ)
    {f : Spacetime (n + 1) → ℝ} (hf_cont : Continuous f) (hf_cs : HasCompactSupport f)
    (kPerp : EuclideanSpace ℝ (Fin n)) :
    DifferentiableOn ℂ (fun z => wedgeWavepacket u m f z kPerp)
      {z : ℂ | -Real.pi < z.im ∧ z.im < 0} :=
  (wedgeWavepacket_differentiable u m hf_cont hf_cs kPerp).differentiableOn

theorem wedgeWavepacket_continuousOn_strip {n : ℕ} (u : MassShell.Space (n + 1)) (m : ℝ)
    {f : Spacetime (n + 1) → ℝ} (hf_cont : Continuous f) (hf_cs : HasCompactSupport f)
    (kPerp : EuclideanSpace ℝ (Fin n)) :
    ContinuousOn (fun z => wedgeWavepacket u m f z kPerp)
      {z : ℂ | -Real.pi ≤ z.im ∧ z.im ≤ 0} :=
  (wedgeWavepacket_differentiable u m hf_cont hf_cs kPerp).continuous.continuousOn

/-- **Bisognano–Wichmann Half-Turn Identity:**
shifting complex rapidity by `-π i` maps the wavepacket to its complex conjugate at `-kPerp`. -/
theorem bisognano_wichmann_half_turn {n : ℕ} (u : MassShell.Space (n + 1)) (m : ℝ)
    (f : Spacetime (n + 1) → ℝ) (s : ℝ) (kPerp : EuclideanSpace ℝ (Fin n)) :
    wedgeWavepacket u m f ((s : ℂ) - Real.pi * Complex.I) kPerp =
      star (wedgeWavepacket u m f (s : ℂ) (-kPerp)) := by
  unfold wedgeWavepacket
  change _ = (starRingEnd ℂ) (∫ p : Spacetime (n + 1), _)
  rw [← integral_conj]
  refine integral_congr_ae (ae_of_all _ fun p => ?_)
  have hcosh : Complex.cosh ((s : ℂ) - Real.pi * Complex.I) = -Complex.cosh (s : ℂ) := by
    rw [Complex.cosh_sub, Complex.cosh_mul_I, Complex.sinh_mul_I, Complex.cos_pi, Complex.sin_pi]
    ring
  have hsinh : Complex.sinh ((s : ℂ) - Real.pi * Complex.I) = -Complex.sinh (s : ℂ) := by
    rw [Complex.sinh_sub, Complex.cosh_mul_I, Complex.sinh_mul_I, Complex.cos_pi, Complex.sin_pi]
    ring
  simp only [map_mul, Complex.conj_ofReal, ← Complex.exp_conj,
    map_sub, map_neg, Complex.conj_I, mPerp_neg, inner_neg_left, Complex.ofReal_neg, hcosh, hsinh]
  have hcs : starRingEnd ℂ (Complex.cosh (s : ℂ)) = Complex.cosh (s : ℂ) := by
    rw [← Complex.ofReal_cosh, Complex.conj_ofReal]
  have hsn : starRingEnd ℂ (Complex.sinh (s : ℂ)) = Complex.sinh (s : ℂ) := by
    rw [← Complex.ofReal_sinh, Complex.conj_ofReal]
  rw [hcs, hsn]
  congr 2
  ring

/-- Action of a directional Lorentz boost along `u` on `wedgeWavepacket` is an exact rapidity
shift `z ↦ z - η`. -/
theorem wedgeWavepacket_lorentzBoost {n : ℕ} (u : MassShell.Space (n + 1)) (hu : ‖u‖ = 1)
    (m : ℝ) (f : Spacetime (n + 1) → ℝ) (η : ℝ) (z : ℂ) (kPerp : EuclideanSpace ℝ (Fin n)) :
    wedgeWavepacket u m (fun p => f ((DotProduct.directionalBoostLorentz u hu η).symm p)) z kPerp =
      wedgeWavepacket u m f (z - (η : ℂ)) kPerp := by
  let Λ := DotProduct.directionalBoostLorentz u hu η
  have hmp : MeasurePreserving Λ.symm.toMeasurableEquiv (volume : Measure (Spacetime (n + 1))) volume :=
    Λ.symm.measurePreserving_volume
  unfold wedgeWavepacket
  rw [← hmp.integral_comp' (fun q : Spacetime (n + 1) =>
    (f q : ℂ) * Complex.exp (Complex.I *
      ((mPerp m kPerp : ℂ) * ((q.1 : ℂ) * Complex.cosh (z - (η : ℂ)) -
        (xPar u q : ℂ) * Complex.sinh (z - (η : ℂ))) -
        (inner ℝ kPerp (projPerp u q.2) : ℂ))))]
  refine integral_congr_ae (ae_of_all _ fun p => ?_)
  dsimp only
  have hinv : Λ.symm.toMeasurableEquiv p = DotProduct.MassShell.ambientBoost u (-η) p := by
    change (Λ⁻¹) p = _
    rw [DotProduct.directionalBoostLorentz_inv, DotProduct.directionalBoostLorentz_apply]
  have huu : inner ℝ u u = 1 := by rw [real_inner_self_eq_norm_sq, hu, one_pow]
  have hq1 : (Λ.symm.toMeasurableEquiv p).1 = Real.cosh η * p.1 - Real.sinh η * xPar u p := by
    rw [hinv]
    change Real.cosh (-η) * p.1 + Real.sinh (-η) * inner ℝ u p.2 = _
    rw [Real.cosh_neg, Real.sinh_neg]
    unfold xPar
    ring
  have hqx : xPar u (Λ.symm.toMeasurableEquiv p) = Real.cosh η * xPar u p - Real.sinh η * p.1 := by
    rw [hinv]
    unfold xPar
    change inner ℝ u (p.2 + ((Real.cosh (-η) - 1) * inner ℝ u p.2 + Real.sinh (-η) * p.1) • u) = _
    rw [inner_add_right, real_inner_smul_right, huu, Real.cosh_neg, Real.sinh_neg]
    ring
  have hqperp : projPerp u (Λ.symm.toMeasurableEquiv p).2 = projPerp u p.2 := by
    rw [hinv]
    exact projPerp_ambientBoost hu (-η) p
  rw [DotProduct.OrthochronousLorentz.toMeasurableEquiv_apply] at hq1 hqx hqperp ⊢
  change (f (Λ.symm p) : ℂ) * Complex.exp (Complex.I *
      ((mPerp m kPerp : ℂ) * ((p.1 : ℂ) * Complex.cosh z - (xPar u p : ℂ) * Complex.sinh z) -
        (inner ℝ kPerp (projPerp u p.2) : ℂ))) =
    (f (Λ.symm p) : ℂ) * Complex.exp (Complex.I *
      ((mPerp m kPerp : ℂ) * (((Λ.symm p).1 : ℂ) * Complex.cosh (z - (η : ℂ)) -
        (xPar u (Λ.symm p) : ℂ) * Complex.sinh (z - (η : ℂ))) -
        (inner ℝ kPerp (projPerp u (Λ.symm p).2) : ℂ)))
  rw [hq1, hqx, hqperp, Complex.cosh_sub, Complex.sinh_sub, ← Complex.ofReal_cosh,
    ← Complex.ofReal_sinh]
  have hcsq : Complex.cosh (η : ℂ) ^ 2 - Complex.sinh (η : ℂ) ^ 2 = 1 := by
    rw [← Complex.ofReal_cosh, ← Complex.ofReal_sinh, ← Complex.ofReal_pow, ← Complex.ofReal_pow,
      ← Complex.ofReal_sub, Real.cosh_sq_sub_sinh_sq, Complex.ofReal_one]
  congr 3
  push_cast
  linear_combination -((mPerp m kPerp : ℂ) *
    ((p.1 : ℂ) * Complex.cosh z - (xPar u p : ℂ) * Complex.sinh z)) * hcsq

end WedgeWavepackets

/-! ## 3. Schwartz Rapid Decay, `2π`-KMS Strip Analyticity, Weyl KMS, Unruh Scaling & Planck Balance -/

section RapidDecayIBP

private lemma lineDerivOp_tsupport_subset {E : Type*} [NormedAddCommGroup E] [NormedSpace ℝ E]
    (v : E) (f : 𝓢(E, ℝ)) :
    tsupport ((LineDeriv.lineDerivOp v f : 𝓢(E, ℝ)) : E → ℝ) ⊆ tsupport (f : E → ℝ) := by
  refine closure_minimal ?_ isClosed_closure
  intro x hx
  by_contra hnot
  have hev : (f : E → ℝ) =ᶠ[𝓝 x] 0 := notMem_tsupport_iff_eventuallyEq.mp hnot
  have hf0 : fderiv ℝ (f : E → ℝ) x = 0 :=
    hev.fderiv_eq.trans (hasFDerivAt_const (0 : ℝ) x).fderiv
  have h0 : (LineDeriv.lineDerivOp v f) x = 0 := by
    rw [SchwartzMap.lineDerivOp_apply_eq_fderiv, hf0]
    simp
  exact hx h0

private lemma lineDerivOp_hasCompactSupport {E : Type*} [NormedAddCommGroup E] [NormedSpace ℝ E]
    (v : E) {f : 𝓢(E, ℝ)} (hf : HasCompactSupport f) :
    HasCompactSupport (LineDeriv.lineDerivOp v f) :=
  HasCompactSupport.of_support_subset_isCompact hf.isCompact
    ((subset_tsupport _).trans (lineDerivOp_tsupport_subset v f))

private lemma lineDerivOp_tsupport_wedge {n : ℕ} {u : MassShell.Space (n + 1)} (v : Spacetime (n + 1))
    {f : 𝓢(Spacetime (n + 1), ℝ)} (hw : tsupport (f : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u) :
    tsupport ((LineDeriv.lineDerivOp v f : 𝓢(Spacetime (n + 1), ℝ)) : Spacetime (n + 1) → ℝ) ⊆
      RightRindlerWedge u :=
  (lineDerivOp_tsupport_subset v f).trans hw

private lemma smulLeftCLM_hasCompactSupport {E : Type*} [NormedAddCommGroup E] [NormedSpace ℝ E]
    {a : E → ℝ} (ha : a.HasTemperateGrowth) {f : 𝓢(E, ℝ)} (hf : HasCompactSupport f) :
    HasCompactSupport (SchwartzMap.smulLeftCLM ℝ a f) := by
  refine HasCompactSupport.of_support_subset_isCompact hf.isCompact fun x hx => ?_
  by_contra hnot
  have hf0 : f x = 0 := by
    by_contra hne
    exact hnot (subset_tsupport _ hne)
  have h0 : (SchwartzMap.smulLeftCLM ℝ a f) x = 0 := by
    rw [SchwartzMap.smulLeftCLM_apply_apply ha, smul_eq_mul, hf0, mul_zero]
  exact hx h0

private lemma smulLeftCLM_tsupport_subset {E : Type*} [NormedAddCommGroup E] [NormedSpace ℝ E]
    {a : E → ℝ} (ha : a.HasTemperateGrowth) (f : 𝓢(E, ℝ)) :
    tsupport ((SchwartzMap.smulLeftCLM ℝ a f : 𝓢(E, ℝ)) : E → ℝ) ⊆ tsupport (f : E → ℝ) := by
  refine closure_minimal ?_ isClosed_closure
  intro x hx
  by_contra hnot
  have hf0 : f x = 0 := by
    by_contra hne
    exact hnot (subset_tsupport _ hne)
  have h0 : (SchwartzMap.smulLeftCLM ℝ a f) x = 0 := by
    rw [SchwartzMap.smulLeftCLM_apply_apply ha, smul_eq_mul, hf0, mul_zero]
  exact hx h0

private lemma ibp_1d_exp {z : ℂ} {g g' : ℝ → ℝ}
    (hg_cs : HasCompactSupport g) (hg_cont : Continuous g) (hg'_cont : Continuous g')
    (hd : ∀ t : ℝ, HasDerivAt g (g' t) t) :
    (Complex.I * z) * (∫ t : ℝ, (g t : ℂ) * Complex.exp (Complex.I * z * (t : ℂ))) =
      -(∫ t : ℝ, (g' t : ℂ) * Complex.exp (Complex.I * z * (t : ℂ))) := by
  obtain ⟨R, hR⟩ := hg_cs.isBounded.subset_closedBall (0 : ℝ)
  let A : ℝ := -(max R 0 + 1)
  let B : ℝ := max R 0 + 1
  have hAB : A ≤ B := by dsimp [A, B]; linarith [le_max_right R 0]
  have hz_out : ∀ t : ℝ, t ∉ Set.Icc (-(max R 0)) (max R 0) → g t = 0 := fun t ht => by
    by_contra hne
    have hm := hR (subset_tsupport g hne)
    rw [Metric.mem_closedBall, dist_zero_right, Real.norm_eq_abs] at hm
    have hle : |t| ≤ max R 0 := hm.trans (le_max_left _ _)
    exact ht ⟨by linarith [(abs_le.mp hle).1], (abs_le.mp hle).2⟩
  have hz_out' : ∀ t : ℝ, t ∉ Set.Icc (-(max R 0)) (max R 0) → g' t = 0 := fun t ht => by
    have hev : g =ᶠ[𝓝 t] 0 := by
      filter_upwards [isClosed_Icc.isOpen_compl.mem_nhds ht] with s hs
      exact hz_out s hs
    exact (hd t).unique ((hasDerivAt_const t (0 : ℝ)).congr_of_eventuallyEq hev)
  let F : ℝ → ℂ := fun t => (g t : ℂ) * Complex.exp (Complex.I * z * (t : ℂ))
  let F' : ℝ → ℂ := fun t =>
    (Complex.I * z) * ((g t : ℂ) * Complex.exp (Complex.I * z * (t : ℂ))) +
      (g' t : ℂ) * Complex.exp (Complex.I * z * (t : ℂ))
  have hF_deriv : ∀ t : ℝ, HasDerivAt F (F' t) t := fun t => by
    have h1 : HasDerivAt (fun s : ℝ => (g s : ℂ)) (g' t : ℂ) t :=
      Complex.ofRealCLM.hasFDerivAt.comp_hasDerivAt t (hd t)
    have h2 : HasDerivAt (fun s : ℝ => Complex.I * z * (s : ℂ)) (Complex.I * z) t := by
      simpa using Complex.ofRealCLM.hasDerivAt.const_mul (Complex.I * z)
    have h3 := (Complex.hasDerivAt_exp _).comp t h2
    refine (h1.mul h3).congr_deriv ?_
    dsimp [F']
    ring
  have hF'_cont : Continuous F' := by
    unfold F'
    refine (continuous_const.mul ((Complex.continuous_ofReal.comp hg_cont).mul
      (Complex.continuous_exp.comp (continuous_const.mul Complex.continuous_ofReal)))).add
      ((Complex.continuous_ofReal.comp hg'_cont).mul
      (Complex.continuous_exp.comp (continuous_const.mul Complex.continuous_ofReal)))
  have hFA : F A = 0 := by
    have hnot : A ∉ Set.Icc (-(max R 0)) (max R 0) := fun h => by
      dsimp [A] at h; linarith [h.1]
    simp [F, hz_out A hnot]
  have hFB : F B = 0 := by
    have hnot : B ∉ Set.Icc (-(max R 0)) (max R 0) := fun h => by
      dsimp [B] at h; linarith [h.2]
    simp [F, hz_out B hnot]
  have hF'_zero : ∀ t : ℝ, t ∉ Set.Ioc A B → F' t = 0 := fun t ht => by
    have hnot : t ∉ Set.Icc (-(max R 0)) (max R 0) := fun hm =>
      ht ⟨by dsimp [A]; linarith [hm.1], by dsimp [B]; linarith [hm.2]⟩
    simp [F', hz_out t hnot, hz_out' t hnot]
  have hint_zero : ∫ t : ℝ, F' t = 0 := by
    have heq : ∫ t : ℝ, F' t = ∫ t in Set.Ioc A B, F' t := by
      rw [← integral_indicator measurableSet_Ioc]
      refine integral_congr_ae (ae_of_all _ fun t => ?_)
      by_cases ht : t ∈ Set.Ioc A B
      · rw [Set.indicator_of_mem ht]
      · rw [Set.indicator_of_notMem ht, hF'_zero t ht]
    rw [heq, ← intervalIntegral.integral_of_le hAB,
      intervalIntegral.integral_eq_sub_of_hasDerivAt (fun t _ => hF_deriv t)
        (hF'_cont.intervalIntegrable A B), hFA, hFB, sub_self]
  have hint1 : Integrable (fun t : ℝ =>
      (Complex.I * z) * ((g t : ℂ) * Complex.exp (Complex.I * z * (t : ℂ)))) := by
    refine (continuous_const.mul ((Complex.continuous_ofReal.comp hg_cont).mul
      (Complex.continuous_exp.comp (continuous_const.mul Complex.continuous_ofReal)))).integrable_of_hasCompactSupport
      (hg_cs.comp_left Complex.ofReal_zero |>.mul_right.mul_left)
  have hint2 : Integrable (fun t : ℝ => (g' t : ℂ) * Complex.exp (Complex.I * z * (t : ℂ))) := by
    have hcs' : HasCompactSupport g' := HasCompactSupport.of_support_subset_isCompact isCompact_Icc
      fun t ht => by by_contra hnot; exact ht (hz_out' t hnot)
    exact ((Complex.continuous_ofReal.comp hg'_cont).mul
      (Complex.continuous_exp.comp (continuous_const.mul Complex.continuous_ofReal))).integrable_of_hasCompactSupport
      (hcs'.comp_left Complex.ofReal_zero |>.mul_right)
  rw [show (∫ t : ℝ, F' t) =
      (∫ t : ℝ, (Complex.I * z) * ((g t : ℂ) * Complex.exp (Complex.I * z * (t : ℂ)))) +
        ∫ t : ℝ, (g' t : ℂ) * Complex.exp (Complex.I * z * (t : ℂ)) from integral_add hint1 hint2,
    integral_const_mul] at hint_zero
  exact eq_neg_of_add_eq_zero_left hint_zero

private lemma schwartz_lineDerivOp_hasDerivAt {n : ℕ} (f : 𝓢(Spacetime (n + 1), ℝ))
    (p₀ v : Spacetime (n + 1)) (t : ℝ) :
    HasDerivAt (fun s : ℝ => f (p₀ + s • v)) ((LineDeriv.lineDerivOp v f) (p₀ + t • v)) t := by
  rw [SchwartzMap.lineDerivOp_apply_eq_fderiv]
  have hdiff : DifferentiableAt ℝ (f : Spacetime (n + 1) → ℝ) (p₀ + t • v) :=
    ((f.smooth 1).differentiable (by simp)).differentiableAt
  have hline : HasDerivAt (fun s : ℝ => p₀ + s • v) v t := by
    simpa using ((hasDerivAt_id t).smul_const v).const_add p₀
  exact hdiff.hasFDerivAt.comp_hasDerivAt t hline

private lemma hasCompactSupport_timeSlice {n : ℕ} {f : Spacetime (n + 1) → ℝ}
    (hf : HasCompactSupport f) (x : MassShell.Space (n + 1)) :
    HasCompactSupport (fun t : ℝ => f (t, x)) := by
  obtain ⟨R, hR⟩ := hf.isBounded.subset_closedBall (0 : Spacetime (n + 1))
  refine HasCompactSupport.of_support_subset_isCompact (isCompact_Icc (a := -R) (b := R)) fun t ht => ?_
  have hm := hR (subset_tsupport f ht)
  rw [Metric.mem_closedBall, dist_zero_right] at hm
  have hle : |t| ≤ R := (norm_fst_le (t, x)).trans hm
  exact abs_le.mp hle

private lemma hasCompactSupport_parSlice {n : ℕ} {u : MassShell.Space (n + 1)} (_hu : ‖u‖ = 1)
    {f : Spacetime (n + 1) → ℝ} (hf : HasCompactSupport f)
    (t : ℝ) (xPerp : EuclideanSpace ℝ (Fin n)) :
    HasCompactSupport (fun xParCoord : ℝ =>
      f (t, alignSplitEquiv u (xParCoord, xPerp))) := by
  obtain ⟨R, hR⟩ := hf.isBounded.subset_closedBall (0 : Spacetime (n + 1))
  refine HasCompactSupport.of_support_subset_isCompact (isCompact_Icc (a := -R) (b := R)) fun s hs => ?_
  have hm := hR (subset_tsupport f hs)
  rw [Metric.mem_closedBall, dist_zero_right] at hm
  have hle1 : ‖alignSplitEquiv u (s, xPerp)‖ ≤ R := (norm_snd_le _).trans hm
  have hnorm_sq : ‖alignSplitEquiv u (s, xPerp)‖ ^ 2 = s ^ 2 + ‖xPerp‖ ^ 2 := by
    change ‖DotProduct.MassShell.align u ((DotProduct.MassShell.split n).symm (s, xPerp))‖ ^ 2 = _
    rw [(DotProduct.MassShell.align u).norm_map, DotProduct.MassShell.split_norm_sq,
      (DotProduct.MassShell.split n).apply_symm_apply]
  have hle : |s| ≤ R := by
    have h0 : 0 ≤ R := (norm_nonneg _).trans hle1
    have hsq1 : ‖alignSplitEquiv u (s, xPerp)‖ ^ 2 ≤ R ^ 2 :=
      pow_le_pow_left₀ (norm_nonneg _) hle1 2
    have hsq : |s| ^ 2 ≤ R ^ 2 := by
      rw [sq_abs]
      nlinarith [sq_nonneg ‖xPerp‖, hnorm_sq, hsq1]
    exact (sq_le_sq₀ (abs_nonneg s) h0).mp hsq
  exact abs_le.mp hle

private lemma wedgeWavepacket_ibp_time {n : ℕ} (u : MassShell.Space (n + 1)) (m : ℝ)
    {f : 𝓢(Spacetime (n + 1), ℝ)} (hf_cs : HasCompactSupport f) (z : ℂ)
    (kPerp : EuclideanSpace ℝ (Fin n)) :
    (Complex.I * (mPerp m kPerp : ℂ) * Complex.cosh z) * wedgeWavepacket u m f z kPerp =
      -wedgeWavepacket u m (LineDeriv.lineDerivOp ((1 : ℝ), (0 : MassShell.Space (n + 1))) f) z kPerp := by
  let e₀ : Spacetime (n + 1) := (1, 0)
  let df := LineDeriv.lineDerivOp e₀ f
  let F : ℝ × MassShell.Space (n + 1) → ℂ := fun p =>
    (f p : ℂ) * Complex.exp (Complex.I *
      ((mPerp m kPerp : ℂ) * ((p.1 : ℂ) * Complex.cosh z - (xPar u p : ℂ) * Complex.sinh z) -
        (inner ℝ kPerp (projPerp u p.2) : ℂ)))
  let G : ℝ × MassShell.Space (n + 1) → ℂ := fun p =>
    (df p : ℂ) * Complex.exp (Complex.I *
      ((mPerp m kPerp : ℂ) * ((p.1 : ℂ) * Complex.cosh z - (xPar u p : ℂ) * Complex.sinh z) -
        (inner ℝ kPerp (projPerp u p.2) : ℂ)))
  have hF_int : Integrable F (volume.prod volume) :=
    wedgeWavepacket_integrand_integrable u m f.continuous hf_cs z kPerp
  have hG_int : Integrable G (volume.prod volume) :=
    wedgeWavepacket_integrand_integrable u m df.continuous (lineDerivOp_hasCompactSupport e₀ hf_cs) z kPerp
  change (Complex.I * (mPerp m kPerp : ℂ) * Complex.cosh z) * (∫ p, F p) = -(∫ p, G p)
  rw [show (volume : Measure (Spacetime (n + 1))) = volume.prod volume from rfl,
    integral_prod_symm F hF_int, integral_prod_symm G hG_int, ← integral_const_mul, ← integral_neg]
  refine integral_congr_ae (ae_of_all _ fun x => ?_)
  dsimp only
  let tailExp : ℂ := Complex.exp (Complex.I *
    (-(mPerp m kPerp : ℂ) * (inner ℝ u x : ℂ) * Complex.sinh z - (inner ℝ kPerp (projPerp u x) : ℂ)))
  have hF_eq : (fun t : ℝ => F (t, x)) = fun t =>
      tailExp * ((f (t, x) : ℂ) * Complex.exp (Complex.I * ((mPerp m kPerp : ℂ) * Complex.cosh z) * (t : ℂ))) := by
    funext t
    dsimp [F, tailExp, xPar]
    rw [mul_left_comm, ← Complex.exp_add]
    congr 2
    ring
  have hG_eq : (fun t : ℝ => G (t, x)) = fun t =>
      tailExp * ((df (t, x) : ℂ) * Complex.exp (Complex.I * ((mPerp m kPerp : ℂ) * Complex.cosh z) * (t : ℂ))) := by
    funext t
    dsimp [G, tailExp, xPar]
    rw [mul_left_comm, ← Complex.exp_add]
    congr 2
    ring
  rw [hF_eq, hG_eq, integral_const_mul, integral_const_mul]
  have hibp := ibp_1d_exp (z := (mPerp m kPerp : ℂ) * Complex.cosh z)
    (g := fun t => f (t, x)) (g' := fun t => df (t, x))
    (hasCompactSupport_timeSlice hf_cs x)
    (f.continuous.comp (continuous_id.prodMk continuous_const))
    (df.continuous.comp (continuous_id.prodMk continuous_const))
    (fun t => by
      have hd := schwartz_lineDerivOp_hasDerivAt f (0, x) e₀ t
      have hpt : ∀ s : ℝ, (0, x) + s • e₀ = (s, x) := fun s => by ext <;> simp [e₀]
      simpa only [hpt] using hd)
  calc (Complex.I * (mPerp m kPerp : ℂ) * Complex.cosh z) *
        (tailExp * ∫ t : ℝ, (f (t, x) : ℂ) * Complex.exp (Complex.I * ((mPerp m kPerp : ℂ) * Complex.cosh z) * (t : ℂ)))
      = tailExp * ((Complex.I * ((mPerp m kPerp : ℂ) * Complex.cosh z)) *
          ∫ t : ℝ, (f (t, x) : ℂ) * Complex.exp (Complex.I * ((mPerp m kPerp : ℂ) * Complex.cosh z) * (t : ℂ))) := by
          ring
    _ = tailExp * (-(∫ t : ℝ, (df (t, x) : ℂ) * Complex.exp (Complex.I * ((mPerp m kPerp : ℂ) * Complex.cosh z) * (t : ℂ)))) := by
          rw [hibp]
    _ = -(tailExp * ∫ t : ℝ, (df (t, x) : ℂ) * Complex.exp (Complex.I * ((mPerp m kPerp : ℂ) * Complex.cosh z) * (t : ℂ))) := by
          ring

private lemma wedgeWavepacket_ibp_par {n : ℕ} (u : MassShell.Space (n + 1)) (hu : ‖u‖ = 1)
    (m : ℝ) {f : 𝓢(Spacetime (n + 1), ℝ)} (hf_cs : HasCompactSupport f) (z : ℂ)
    (kPerp : EuclideanSpace ℝ (Fin n)) :
    (-Complex.I * (mPerp m kPerp : ℂ) * Complex.sinh z) * wedgeWavepacket u m f z kPerp =
      -wedgeWavepacket u m (LineDeriv.lineDerivOp ((0 : ℝ), u) f) z kPerp := by
  let eu : Spacetime (n + 1) := (0, u)
  let df := LineDeriv.lineDerivOp eu f
  let perm : (ℝ × EuclideanSpace ℝ (Fin n)) × ℝ ≃ᵐ ℝ × (ℝ × EuclideanSpace ℝ (Fin n)) :=
    (MeasurableEquiv.prodAssoc).trans ((MeasurableEquiv.refl ℝ).prodCongr MeasurableEquiv.prodComm)
  have hperm_mp : MeasurePreserving perm
      ((volume.prod volume).prod volume) (volume.prod (volume.prod volume)) :=
    ((MeasurePreserving.id volume).prod Measure.measurePreserving_swap).comp
      (MeasureTheory.measurePreserving_prodAssoc volume volume volume)
  let e : (ℝ × EuclideanSpace ℝ (Fin n)) × ℝ ≃ᵐ Spacetime (n + 1) :=
    perm.trans ((MeasurableEquiv.refl ℝ).prodCongr (alignSplitEquiv u))
  have hmp : MeasurePreserving e ((volume.prod volume).prod volume)
      (volume : Measure (Spacetime (n + 1))) :=
    ((MeasurePreserving.id volume).prod (measurePreserving_alignSplitEquiv u)).comp hperm_mp
  let F : Spacetime (n + 1) → ℂ := fun p =>
    (f p : ℂ) * Complex.exp (Complex.I *
      ((mPerp m kPerp : ℂ) * ((p.1 : ℂ) * Complex.cosh z - (xPar u p : ℂ) * Complex.sinh z) -
        (inner ℝ kPerp (projPerp u p.2) : ℂ)))
  let G : Spacetime (n + 1) → ℂ := fun p =>
    (df p : ℂ) * Complex.exp (Complex.I *
      ((mPerp m kPerp : ℂ) * ((p.1 : ℂ) * Complex.cosh z - (xPar u p : ℂ) * Complex.sinh z) -
        (inner ℝ kPerp (projPerp u p.2) : ℂ)))
  have hF_int : Integrable F volume :=
    wedgeWavepacket_integrand_integrable u m f.continuous hf_cs z kPerp
  have hG_int : Integrable G volume :=
    wedgeWavepacket_integrand_integrable u m df.continuous (lineDerivOp_hasCompactSupport eu hf_cs) z kPerp
  have hFe_int : Integrable (fun q => F (e q)) ((volume.prod volume).prod volume) :=
    (hmp.integrable_comp_emb e.measurableEmbedding).mpr hF_int
  have hGe_int : Integrable (fun q => G (e q)) ((volume.prod volume).prod volume) :=
    (hmp.integrable_comp_emb e.measurableEmbedding).mpr hG_int
  change (-Complex.I * (mPerp m kPerp : ℂ) * Complex.sinh z) * (∫ p, F p) = -(∫ p, G p)
  rw [← hmp.integral_comp' F, ← hmp.integral_comp' G,
    integral_prod _ hFe_int, integral_prod _ hGe_int, ← integral_const_mul, ← integral_neg]
  refine integral_congr_ae (ae_of_all _ fun ⟨t, xPerp⟩ => ?_)
  dsimp only
  let x0 : MassShell.Space (n + 1) :=
    DotProduct.MassShell.align u ((DotProduct.MassShell.split n).symm (0, xPerp))
  have he_apply : ∀ s : ℝ, e ((t, xPerp), s) = (t, s • u + x0) := fun s => by
    change (t, alignSplitEquiv u (s, xPerp)) = (t, s • u + x0)
    rw [alignSplitEquiv_apply_decomp hu s xPerp]
  have hxpar_apply : ∀ s : ℝ, xPar u (e ((t, xPerp), s)) = s := fun s => by
    have hs := alignSplitEquiv_symm_apply hu (alignSplitEquiv u (s, xPerp))
    rw [(alignSplitEquiv u).symm_apply_apply] at hs
    exact (congrArg Prod.fst hs).symm
  have hperp_apply : ∀ s : ℝ, projPerp u (e ((t, xPerp), s)).2 = xPerp := fun s => by
    have hs := alignSplitEquiv_symm_apply hu (alignSplitEquiv u (s, xPerp))
    rw [(alignSplitEquiv u).symm_apply_apply] at hs
    exact (congrArg Prod.snd hs).symm
  let tailExp : ℂ := Complex.exp (Complex.I *
    ((mPerp m kPerp : ℂ) * (t : ℂ) * Complex.cosh z - (inner ℝ kPerp xPerp : ℂ)))
  have hF_eq : (fun s : ℝ => F (e ((t, xPerp), s))) = fun s =>
      tailExp * ((f (e ((t, xPerp), s)) : ℂ) *
        Complex.exp (Complex.I * (-(mPerp m kPerp : ℂ) * Complex.sinh z) * (s : ℂ))) := by
    funext s
    dsimp [F, tailExp]
    rw [hxpar_apply s, hperp_apply s, mul_left_comm, ← Complex.exp_add]
    congr 2
    have h1 : (e ((t, xPerp), s)).1 = t := rfl
    rw [h1]
    ring
  have hG_eq : (fun s : ℝ => G (e ((t, xPerp), s))) = fun s =>
      tailExp * ((df (e ((t, xPerp), s)) : ℂ) *
        Complex.exp (Complex.I * (-(mPerp m kPerp : ℂ) * Complex.sinh z) * (s : ℂ))) := by
    funext s
    dsimp [G, tailExp]
    rw [hxpar_apply s, hperp_apply s, mul_left_comm, ← Complex.exp_add]
    congr 2
    have h1 : (e ((t, xPerp), s)).1 = t := rfl
    rw [h1]
    ring
  rw [hF_eq, hG_eq, integral_const_mul, integral_const_mul]
  have hcs_slice : HasCompactSupport (fun s : ℝ => f (e ((t, xPerp), s))) :=
    hasCompactSupport_parSlice hu hf_cs t xPerp
  have hcont_f : Continuous (fun s : ℝ => f (e ((t, xPerp), s))) := by
    simp_rw [he_apply]
    exact f.continuous.comp
      (continuous_const.prodMk ((continuous_id.smul continuous_const).add continuous_const))
  have hcont_df : Continuous (fun s : ℝ => df (e ((t, xPerp), s))) := by
    simp_rw [he_apply]
    exact df.continuous.comp
      (continuous_const.prodMk ((continuous_id.smul continuous_const).add continuous_const))
  have hd_slice : ∀ s : ℝ,
      HasDerivAt (fun r : ℝ => f (e ((t, xPerp), r))) (df (e ((t, xPerp), s))) s := by
    intro s
    simp_rw [he_apply]
    have hd := schwartz_lineDerivOp_hasDerivAt f (t, x0) eu s
    have hpt : ∀ r : ℝ, (t, x0) + r • eu = (t, r • u + x0) := fun r => by
      ext <;> simp [eu, add_comm]
    simpa only [hpt] using hd
  have hibp := ibp_1d_exp (z := -(mPerp m kPerp : ℂ) * Complex.sinh z)
    (g := fun s => f (e ((t, xPerp), s))) (g' := fun s => df (e ((t, xPerp), s)))
    hcs_slice hcont_f hcont_df hd_slice
  calc (-Complex.I * (mPerp m kPerp : ℂ) * Complex.sinh z) *
        (tailExp * ∫ s : ℝ, (f (e ((t, xPerp), s)) : ℂ) *
          Complex.exp (Complex.I * (-(mPerp m kPerp : ℂ) * Complex.sinh z) * (s : ℂ)))
      = tailExp * ((Complex.I * (-(mPerp m kPerp : ℂ) * Complex.sinh z)) *
          ∫ s : ℝ, (f (e ((t, xPerp), s)) : ℂ) *
            Complex.exp (Complex.I * (-(mPerp m kPerp : ℂ) * Complex.sinh z) * (s : ℂ))) := by
          ring
    _ = tailExp * (-(∫ s : ℝ, (df (e ((t, xPerp), s)) : ℂ) *
          Complex.exp (Complex.I * (-(mPerp m kPerp : ℂ) * Complex.sinh z) * (s : ℂ)))) := by
          rw [hibp]
    _ = -(tailExp * ∫ s : ℝ, (df (e ((t, xPerp), s)) : ℂ) *
          Complex.exp (Complex.I * (-(mPerp m kPerp : ℂ) * Complex.sinh z) * (s : ℂ))) := by
          ring

private lemma wedgeWavepacket_pow_decay {n : ℕ} (u : MassShell.Space (n + 1)) (hu : ‖u‖ = 1)
    (m : ℝ) :
    ∀ K : ℕ, ∀ (f : 𝓢(Spacetime (n + 1), ℝ)),
      HasCompactSupport f →
      tsupport (f : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u →
      ∃ C : ℝ, 0 ≤ C ∧ ∀ {z : ℂ}, z.im ∈ Set.Icc (-Real.pi) 0 →
        ∀ kPerp : EuclideanSpace ℝ (Fin n),
          (mPerp m kPerp * Real.cosh z.re) ^ K * ‖wedgeWavepacket u m f z kPerp‖ ≤ C := by
  intro K
  induction K with
  | zero =>
    intro f hf_cs hf_w
    refine ⟨∫ p : Spacetime (n + 1), |f p|, integral_nonneg fun _ => abs_nonneg _,
      fun {z} hz kPerp => ?_⟩
    simpa only [pow_zero, one_mul] using
      wedgeWavepacket_norm_le_on_strip u m f.continuous hf_cs hf_w hz kPerp
  | succ K ih =>
    intro f hf_cs hf_w
    let e₀ : Spacetime (n + 1) := (1, 0)
    let eu : Spacetime (n + 1) := (0, u)
    let f_t := LineDeriv.lineDerivOp e₀ f
    let f_u := LineDeriv.lineDerivOp eu f
    obtain ⟨C₁, hC₁, hB₁⟩ := ih f_t (lineDerivOp_hasCompactSupport e₀ hf_cs)
      (lineDerivOp_tsupport_wedge e₀ hf_w)
    obtain ⟨C₂, hC₂, hB₂⟩ := ih f_u (lineDerivOp_hasCompactSupport eu hf_cs)
      (lineDerivOp_tsupport_wedge eu hf_w)
    refine ⟨C₁ + C₂, add_nonneg hC₁ hC₂, fun {z} hz kPerp => ?_⟩
    have hpow_le : (mPerp m kPerp * Real.cosh z.re) ^ (K + 1) * ‖wedgeWavepacket u m f z kPerp‖ ≤
        (mPerp m kPerp * Real.cosh z.re) ^ K *
          (mPerp m kPerp * (‖Complex.cosh z‖ + ‖Complex.sinh z‖) *
            ‖wedgeWavepacket u m f z kPerp‖) := by
      rw [pow_succ]
      have hnonneg : 0 ≤ (mPerp m kPerp * Real.cosh z.re) ^ K * ‖wedgeWavepacket u m f z kPerp‖ :=
        mul_nonneg (pow_nonneg (mul_nonneg (mPerp_nonneg m kPerp) (Real.cosh_pos z.re).le) K)
          (norm_nonneg _)
      have hcosh : mPerp m kPerp * Real.cosh z.re ≤
          mPerp m kPerp * (‖Complex.cosh z‖ + ‖Complex.sinh z‖) :=
        mul_le_mul_of_nonneg_left (cosh_le_norm_cosh_add_norm_sinh z) (mPerp_nonneg m kPerp)
      calc (mPerp m kPerp * Real.cosh z.re) ^ K * (mPerp m kPerp * Real.cosh z.re) *
            ‖wedgeWavepacket u m f z kPerp‖
          = (mPerp m kPerp * Real.cosh z.re) ^ K * ‖wedgeWavepacket u m f z kPerp‖ *
              (mPerp m kPerp * Real.cosh z.re) := by ring
        _ ≤ (mPerp m kPerp * Real.cosh z.re) ^ K * ‖wedgeWavepacket u m f z kPerp‖ *
              (mPerp m kPerp * (‖Complex.cosh z‖ + ‖Complex.sinh z‖)) :=
            mul_le_mul_of_nonneg_left hcosh hnonneg
        _ = _ := by ring
    have ht_norm : mPerp m kPerp * ‖Complex.cosh z‖ * ‖wedgeWavepacket u m f z kPerp‖ =
        ‖wedgeWavepacket u m f_t z kPerp‖ := by
      have hid := congrArg norm (wedgeWavepacket_ibp_time u m hf_cs z kPerp)
      simp only [norm_mul, Complex.norm_I, one_mul, Complex.norm_real,
        Real.norm_of_nonneg (mPerp_nonneg m kPerp), norm_neg] at hid
      exact hid
    have hu_norm : mPerp m kPerp * ‖Complex.sinh z‖ * ‖wedgeWavepacket u m f z kPerp‖ =
        ‖wedgeWavepacket u m f_u z kPerp‖ := by
      have hid := congrArg norm (wedgeWavepacket_ibp_par u hu m hf_cs z kPerp)
      simp only [norm_mul, norm_neg, Complex.norm_I, one_mul, Complex.norm_real,
        Real.norm_of_nonneg (mPerp_nonneg m kPerp)] at hid
      exact hid
    calc (mPerp m kPerp * Real.cosh z.re) ^ (K + 1) * ‖wedgeWavepacket u m f z kPerp‖
        ≤ (mPerp m kPerp * Real.cosh z.re) ^ K *
            (mPerp m kPerp * (‖Complex.cosh z‖ + ‖Complex.sinh z‖) *
              ‖wedgeWavepacket u m f z kPerp‖) := hpow_le
      _ = (mPerp m kPerp * Real.cosh z.re) ^ K * ‖wedgeWavepacket u m f_t z kPerp‖ +
            (mPerp m kPerp * Real.cosh z.re) ^ K * ‖wedgeWavepacket u m f_u z kPerp‖ := by
          rw [← ht_norm, ← hu_norm]
          ring
      _ ≤ C₁ + C₂ := add_le_add (hB₁ hz kPerp) (hB₂ hz kPerp)

theorem wedgeWavepacket_decay_bound {n : ℕ} (u : MassShell.Space (n + 1)) (hu : ‖u‖ = 1)
    (m : ℝ) (K : ℕ) {f : 𝓢(Spacetime (n + 1), ℝ)} (hf_cs : HasCompactSupport f)
    (hf_w : tsupport (f : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u) :
    ∃ C : ℝ, 0 ≤ C ∧ ∀ {z : ℂ}, z.im ∈ Set.Icc (-Real.pi) 0 →
      ∀ kPerp : EuclideanSpace ℝ (Fin n),
        (1 + mPerp m kPerp * Real.cosh z.re) ^ K * ‖wedgeWavepacket u m f z kPerp‖ ≤ C := by
  obtain ⟨C₀, hC₀, hB₀⟩ := wedgeWavepacket_pow_decay u hu m 0 f hf_cs hf_w
  obtain ⟨CK, hCK, hBK⟩ := wedgeWavepacket_pow_decay u hu m K f hf_cs hf_w
  refine ⟨2 ^ K * (C₀ + CK), by positivity, fun {z} hz kPerp => ?_⟩
  set X : ℝ := mPerp m kPerp * Real.cosh z.re
  have hX : 0 ≤ X := mul_nonneg (mPerp_nonneg m kPerp) (Real.cosh_pos z.re).le
  have hpoly : (1 + X) ^ K ≤ 2 ^ K * (1 + X ^ K) := by
    by_cases hX1 : X ≤ 1
    · calc (1 + X) ^ K ≤ (1 + 1 : ℝ) ^ K := pow_le_pow_left₀ (by linarith) (by linarith) K
        _ = 2 ^ K * 1 := by norm_num
        _ ≤ 2 ^ K * (1 + X ^ K) := by
            gcongr; linarith [pow_nonneg hX K]
    · have h1X : 1 ≤ X := le_of_not_ge hX1
      calc (1 + X) ^ K ≤ (X + X : ℝ) ^ K := pow_le_pow_left₀ (by linarith) (by linarith) K
        _ = 2 ^ K * X ^ K := by rw [← two_mul, mul_pow]
        _ ≤ 2 ^ K * (1 + X ^ K) := by gcongr; linarith
  have h0' := hB₀ hz kPerp
  simp only [pow_zero, one_mul] at h0'
  have hK' := hBK hz kPerp
  calc (1 + X) ^ K * ‖wedgeWavepacket u m f z kPerp‖
      ≤ (2 ^ K * (1 + X ^ K)) * ‖wedgeWavepacket u m f z kPerp‖ :=
        mul_le_mul_of_nonneg_right hpoly (norm_nonneg _)
    _ = 2 ^ K * (‖wedgeWavepacket u m f z kPerp‖ + X ^ K * ‖wedgeWavepacket u m f z kPerp‖) := by ring
    _ ≤ 2 ^ K * (C₀ + CK) := mul_le_mul_of_nonneg_left (add_le_add h0' hK') (by positivity)

private lemma real_cosh_ge_quadratic (s : ℝ) :
    (1 + s ^ 2) / 8 ≤ Real.cosh s := by
  have hexp_half : 1 + |s| / 2 ≤ Real.exp (|s| / 2) := by
    linarith [Real.add_one_le_exp (|s| / 2)]
  have hexp_sq : (1 + |s| / 2) ^ 2 ≤ Real.exp |s| := by
    have heq : Real.exp |s| = Real.exp (|s| / 2) ^ 2 := by
      rw [← Real.exp_nat_mul]
      congr 1; ring
    rw [heq]
    exact pow_le_pow_left₀ (by positivity) hexp_half 2
  have h2cosh : Real.exp |s| ≤ 2 * Real.cosh s := by
    rw [Real.cosh_eq]
    have heq : 2 * ((Real.exp s + Real.exp (-s)) / 2) = Real.exp s + Real.exp (-s) := by ring
    rw [heq]
    rcases le_total 0 s with hs | hs
    · rw [abs_of_nonneg hs]; linarith [Real.exp_pos (-s)]
    · rw [abs_of_nonpos hs]; linarith [Real.exp_pos s]
  have hquad : 1 + s ^ 2 / 4 ≤ (1 + |s| / 2) ^ 2 := by
    rw [add_sq, div_pow, sq_abs]
    nlinarith [abs_nonneg s]
  have h8 : (1 + s ^ 2) / 4 ≤ 1 + s ^ 2 / 4 := by linarith
  linarith

private lemma wedgeWavepacket_factor_decay_bound {n : ℕ} (u : MassShell.Space (n + 1)) (hu : ‖u‖ = 1)
    {m : ℝ} (hm : 0 < m) {f : 𝓢(Spacetime (n + 1), ℝ)} (hf_cs : HasCompactSupport f)
    (hf_w : tsupport (f : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u) :
    ∃ C : ℝ, 0 ≤ C ∧ ∀ {z : ℂ}, z.im ∈ Set.Icc (-Real.pi) 0 →
      ∀ kPerp : EuclideanSpace ℝ (Fin n),
        ‖wedgeWavepacket u m f z kPerp‖ ≤
          C * (1 + ‖kPerp‖) ^ (-((n + 2 : ℕ) : ℝ)) * (1 + z.re ^ 2)⁻¹ := by
  obtain ⟨C₀, hC₀, hB⟩ := wedgeWavepacket_decay_bound u hu m (2 * (n + 2)) hf_cs hf_w
  let α : ℝ := max 1 (8 / m)
  have hα_pos : 0 < α := lt_of_lt_of_le zero_lt_one (le_max_left _ _)
  refine ⟨C₀ * α ^ (n + 2), by positivity, fun {z} hz kPerp => ?_⟩
  have hm_le : m ≤ mPerp m kPerp := mPerp_ge_mass hm.le kPerp
  have hn_le : ‖kPerp‖ ≤ mPerp m kPerp := mPerp_ge_norm m kPerp
  have hcosh_ge1 : 1 ≤ Real.cosh z.re := Real.one_le_cosh z.re
  have h1 : 1 + ‖kPerp‖ ≤ 1 + mPerp m kPerp * Real.cosh z.re := by
    have hmul : ‖kPerp‖ ≤ mPerp m kPerp * Real.cosh z.re :=
      (hn_le.trans_eq (mul_one _).symm).trans
        (mul_le_mul_of_nonneg_left hcosh_ge1 (mPerp_nonneg m kPerp))
    linarith
  have h2 : 1 + m * Real.cosh z.re ≤ 1 + mPerp m kPerp * Real.cosh z.re := by
    have := mul_le_mul_of_nonneg_right hm_le (Real.cosh_pos z.re).le
    linarith
  have hpow : (1 + ‖kPerp‖) ^ (n + 2) * (1 + m * Real.cosh z.re) ^ (n + 2) ≤
      (1 + mPerp m kPerp * Real.cosh z.re) ^ (2 * (n + 2)) := by
    have hc_nn : 0 ≤ Real.cosh z.re := (Real.cosh_pos z.re).le
    have h1_nn : 0 ≤ 1 + m * Real.cosh z.re := add_nonneg zero_le_one (mul_nonneg hm.le hc_nn)
    have h2_nn : 0 ≤ 1 + mPerp m kPerp * Real.cosh z.re :=
      add_nonneg zero_le_one (mul_nonneg (mPerp_nonneg m kPerp) hc_nn)
    rw [← mul_pow, pow_mul]
    exact pow_le_pow_left₀ (mul_nonneg (add_nonneg zero_le_one (norm_nonneg _)) h1_nn)
      ((mul_le_mul h1 h2 h1_nn h2_nn).trans_eq (sq _).symm) (n + 2)
  have hquad : 1 + z.re ^ 2 ≤ α * (1 + m * Real.cosh z.re) := by
    have h8 := real_cosh_ge_quadratic z.re
    have hdiv : 1 + z.re ^ 2 ≤ (8 / m) * (m * Real.cosh z.re) := by
      have : (8 / m) * (m * Real.cosh z.re) = 8 * Real.cosh z.re := by
        field_simp [hm.ne']
      linarith [mul_le_mul_of_nonneg_left h8 hm.le]
    calc 1 + z.re ^ 2 ≤ (8 / m) * (m * Real.cosh z.re) := hdiv
      _ ≤ α * (m * Real.cosh z.re) :=
          mul_le_mul_of_nonneg_right (le_max_right _ _) (mul_nonneg hm.le (Real.cosh_pos z.re).le)
      _ ≤ α * (1 + m * Real.cosh z.re) := by
          gcongr; linarith
  have hpow_quad : (1 + z.re ^ 2) ^ (n + 2) ≤ α ^ (n + 2) * (1 + m * Real.cosh z.re) ^ (n + 2) := by
    rw [← mul_pow]
    exact pow_le_pow_left₀ (by positivity) hquad (n + 2)
  have hcomb : (1 + ‖kPerp‖) ^ (n + 2) * (1 + z.re ^ 2) ≤
      α ^ (n + 2) * (1 + mPerp m kPerp * Real.cosh z.re) ^ (2 * (n + 2)) := by
    have h1sq_ge1 : 1 + z.re ^ 2 ≤ (1 + z.re ^ 2) ^ (n + 2) :=
      le_self_pow₀ (by linarith [sq_nonneg z.re]) (by omega)
    calc (1 + ‖kPerp‖) ^ (n + 2) * (1 + z.re ^ 2)
        ≤ (1 + ‖kPerp‖) ^ (n + 2) * (1 + z.re ^ 2) ^ (n + 2) := by gcongr
      _ ≤ (1 + ‖kPerp‖) ^ (n + 2) * (α ^ (n + 2) * (1 + m * Real.cosh z.re) ^ (n + 2)) := by gcongr
      _ = α ^ (n + 2) * ((1 + ‖kPerp‖) ^ (n + 2) * (1 + m * Real.cosh z.re) ^ (n + 2)) := by ring
      _ ≤ α ^ (n + 2) * (1 + mPerp m kPerp * Real.cosh z.re) ^ (2 * (n + 2)) := by gcongr
  have hden_pos : 0 < (1 + ‖kPerp‖) ^ (n + 2) * (1 + z.re ^ 2) := by positivity
  have hb := hB hz kPerp
  have hle : (1 + ‖kPerp‖) ^ (n + 2) * (1 + z.re ^ 2) * ‖wedgeWavepacket u m f z kPerp‖ ≤
      C₀ * α ^ (n + 2) := by
    calc (1 + ‖kPerp‖) ^ (n + 2) * (1 + z.re ^ 2) * ‖wedgeWavepacket u m f z kPerp‖
        ≤ (α ^ (n + 2) * (1 + mPerp m kPerp * Real.cosh z.re) ^ (2 * (n + 2))) *
            ‖wedgeWavepacket u m f z kPerp‖ :=
          mul_le_mul_of_nonneg_right hcomb (norm_nonneg _)
      _ = α ^ (n + 2) * ((1 + mPerp m kPerp * Real.cosh z.re) ^ (2 * (n + 2)) *
            ‖wedgeWavepacket u m f z kPerp‖) := by ring
      _ ≤ α ^ (n + 2) * C₀ := mul_le_mul_of_nonneg_left hb (by positivity)
      _ = C₀ * α ^ (n + 2) := mul_comm _ _
  have hrpow : (1 + ‖kPerp‖) ^ (-((n + 2 : ℕ) : ℝ)) = ((1 + ‖kPerp‖) ^ (n + 2))⁻¹ := by
    rw [Real.rpow_neg (by positivity), Real.rpow_natCast]
  rw [hrpow, mul_assoc, ← mul_inv]
  exact (le_mul_inv_iff₀ hden_pos).mpr (by linarith)

private lemma wedgeWavepacket_deriv_decay_bound {n : ℕ} (u : MassShell.Space (n + 1)) (hu : ‖u‖ = 1)
    {m : ℝ} (hm : 0 < m) {f : 𝓢(Spacetime (n + 1), ℝ)} (hf_cs : HasCompactSupport f)
    (hf_w : tsupport (f : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u) :
    ∃ C : ℝ, 0 ≤ C ∧ ∀ {z : ℂ}, z.im ∈ Set.Icc (-Real.pi) 0 →
      ∀ kPerp : EuclideanSpace ℝ (Fin n),
        ‖deriv (fun w => wedgeWavepacket u m f w kPerp) z‖ ≤
          C * (1 + ‖kPerp‖) ^ (-((n + 2 : ℕ) : ℝ)) * (1 + z.re ^ 2)⁻¹ := by
  have ha1 : (fun p : Spacetime (n + 1) => p.1).HasTemperateGrowth :=
    (ContinuousLinearMap.fst ℝ ℝ (MassShell.Space (n + 1))).hasTemperateGrowth
  have ha2 : (fun p : Spacetime (n + 1) => xPar u p).HasTemperateGrowth :=
    ((innerSL ℝ u).comp (ContinuousLinearMap.snd ℝ ℝ (MassShell.Space (n + 1)))).hasTemperateGrowth
  let f₁ := SchwartzMap.smulLeftCLM ℝ (fun p : Spacetime (n + 1) => p.1) f
  let f₂ := SchwartzMap.smulLeftCLM ℝ (fun p : Spacetime (n + 1) => xPar u p) f
  have hf₁_cs : HasCompactSupport f₁ := smulLeftCLM_hasCompactSupport ha1 hf_cs
  have hf₂_cs : HasCompactSupport f₂ := smulLeftCLM_hasCompactSupport ha2 hf_cs
  have hf₁_w : tsupport (f₁ : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u :=
    (smulLeftCLM_tsupport_subset ha1 f).trans hf_w
  have hf₂_w : tsupport (f₂ : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u :=
    (smulLeftCLM_tsupport_subset ha2 f).trans hf_w
  obtain ⟨C₁, hC₁, hB₁⟩ := wedgeWavepacket_decay_bound u hu m (2 * (n + 2) + 1) hf₁_cs hf₁_w
  obtain ⟨C₂, hC₂, hB₂⟩ := wedgeWavepacket_decay_bound u hu m (2 * (n + 2) + 1) hf₂_cs hf₂_w
  let C₀ := Real.sqrt 2 * (C₁ + C₂)
  let α : ℝ := max 1 (8 / m)
  have hα_pos : 0 < α := lt_of_lt_of_le zero_lt_one (le_max_left _ _)
  refine ⟨C₀ * α ^ (n + 2), by positivity, fun {z} hz kPerp => ?_⟩
  have hderiv_eq : deriv (fun w => wedgeWavepacket u m f w kPerp) z =
      Complex.I * (mPerp m kPerp : ℂ) *
        (Complex.sinh z * wedgeWavepacket u m f₁ z kPerp -
          Complex.cosh z * wedgeWavepacket u m f₂ z kPerp) := by
    have hd := wedgeWavepacket_hasDerivAt u m f.continuous hf_cs z kPerp
    have heq1 : (fun p : Spacetime (n + 1) => p.1 * f p) = (f₁ : Spacetime (n + 1) → ℝ) := by
      ext p; simp [f₁, SchwartzMap.smulLeftCLM_apply_apply ha1]
    have heq2 : (fun p : Spacetime (n + 1) => xPar u p * f p) = (f₂ : Spacetime (n + 1) → ℝ) := by
      ext p; simp [f₂, SchwartzMap.smulLeftCLM_apply_apply ha2]
    rw [hd.deriv, heq1, heq2]
  have hbound0 :
      (1 + mPerp m kPerp * Real.cosh z.re) ^ (2 * (n + 2)) *
        ‖deriv (fun w => wedgeWavepacket u m f w kPerp) z‖ ≤ C₀ := by
    rw [hderiv_eq, norm_mul, norm_mul, Complex.norm_I, one_mul, Complex.norm_real,
      Real.norm_of_nonneg (mPerp_nonneg m kPerp)]
    have hsub : ‖Complex.sinh z * wedgeWavepacket u m f₁ z kPerp -
          Complex.cosh z * wedgeWavepacket u m f₂ z kPerp‖ ≤
        Real.sqrt 2 * Real.cosh z.re *
          (‖wedgeWavepacket u m f₁ z kPerp‖ + ‖wedgeWavepacket u m f₂ z kPerp‖) := by
      calc ‖Complex.sinh z * wedgeWavepacket u m f₁ z kPerp -
            Complex.cosh z * wedgeWavepacket u m f₂ z kPerp‖
          ≤ ‖Complex.sinh z * wedgeWavepacket u m f₁ z kPerp‖ +
              ‖Complex.cosh z * wedgeWavepacket u m f₂ z kPerp‖ := norm_sub_le _ _
        _ = ‖Complex.sinh z‖ * ‖wedgeWavepacket u m f₁ z kPerp‖ +
              ‖Complex.cosh z‖ * ‖wedgeWavepacket u m f₂ z kPerp‖ := by rw [norm_mul, norm_mul]
        _ ≤ (Real.sqrt 2 * Real.cosh z.re) * ‖wedgeWavepacket u m f₁ z kPerp‖ +
              (Real.sqrt 2 * Real.cosh z.re) * ‖wedgeWavepacket u m f₂ z kPerp‖ := by
            gcongr
            · exact norm_sinh_le_sqrt_two z
            · exact norm_cosh_le_sqrt_two z
        _ = _ := by ring
    have hm_le : mPerp m kPerp * Real.cosh z.re ≤ 1 + mPerp m kPerp * Real.cosh z.re := by linarith
    have hm_nn : 0 ≤ mPerp m kPerp := mPerp_nonneg m kPerp
    have hc_nn : 0 ≤ Real.cosh z.re := (Real.cosh_pos z.re).le
    have h1_nn : 0 ≤ 1 + mPerp m kPerp * Real.cosh z.re := add_nonneg zero_le_one (mul_nonneg hm_nn hc_nn)
    have hb1 := hB₁ hz kPerp
    have hb2 := hB₂ hz kPerp
    rw [pow_succ'] at hb1 hb2
    calc (1 + mPerp m kPerp * Real.cosh z.re) ^ (2 * (n + 2)) *
          (mPerp m kPerp * ‖Complex.sinh z * wedgeWavepacket u m f₁ z kPerp -
            Complex.cosh z * wedgeWavepacket u m f₂ z kPerp‖)
        ≤ (1 + mPerp m kPerp * Real.cosh z.re) ^ (2 * (n + 2)) *
            (mPerp m kPerp * (Real.sqrt 2 * Real.cosh z.re *
              (‖wedgeWavepacket u m f₁ z kPerp‖ + ‖wedgeWavepacket u m f₂ z kPerp‖))) := by
            exact mul_le_mul_of_nonneg_left (mul_le_mul_of_nonneg_left hsub hm_nn)
              (pow_nonneg h1_nn _)
      _ = Real.sqrt 2 * ((1 + mPerp m kPerp * Real.cosh z.re) ^ (2 * (n + 2)) *
            (mPerp m kPerp * Real.cosh z.re) *
              (‖wedgeWavepacket u m f₁ z kPerp‖ + ‖wedgeWavepacket u m f₂ z kPerp‖)) := by ring
      _ ≤ Real.sqrt 2 * ((1 + mPerp m kPerp * Real.cosh z.re) ^ (2 * (n + 2)) *
            (1 + mPerp m kPerp * Real.cosh z.re) *
              (‖wedgeWavepacket u m f₁ z kPerp‖ + ‖wedgeWavepacket u m f₂ z kPerp‖)) := by
            exact mul_le_mul_of_nonneg_left
              (mul_le_mul_of_nonneg_right
                (mul_le_mul_of_nonneg_left hm_le (pow_nonneg h1_nn _))
                (add_nonneg (norm_nonneg _) (norm_nonneg _)))
              (Real.sqrt_nonneg 2)
      _ = Real.sqrt 2 * ((1 + mPerp m kPerp * Real.cosh z.re) *
            (1 + mPerp m kPerp * Real.cosh z.re) ^ (2 * (n + 2)) * ‖wedgeWavepacket u m f₁ z kPerp‖ +
            (1 + mPerp m kPerp * Real.cosh z.re) *
            (1 + mPerp m kPerp * Real.cosh z.re) ^ (2 * (n + 2)) * ‖wedgeWavepacket u m f₂ z kPerp‖) := by
            ring
      _ ≤ Real.sqrt 2 * (C₁ + C₂) :=
            mul_le_mul_of_nonneg_left (add_le_add hb1 hb2) (Real.sqrt_nonneg 2)
  have hm_le : m ≤ mPerp m kPerp := mPerp_ge_mass hm.le kPerp
  have hn_le : ‖kPerp‖ ≤ mPerp m kPerp := mPerp_ge_norm m kPerp
  have hcosh_ge1 : 1 ≤ Real.cosh z.re := Real.one_le_cosh z.re
  have h1 : 1 + ‖kPerp‖ ≤ 1 + mPerp m kPerp * Real.cosh z.re := by
    have hmul : ‖kPerp‖ ≤ mPerp m kPerp * Real.cosh z.re :=
      (hn_le.trans_eq (mul_one _).symm).trans
        (mul_le_mul_of_nonneg_left hcosh_ge1 (mPerp_nonneg m kPerp))
    linarith
  have h2 : 1 + m * Real.cosh z.re ≤ 1 + mPerp m kPerp * Real.cosh z.re := by
    have := mul_le_mul_of_nonneg_right hm_le (Real.cosh_pos z.re).le; linarith
  have hpow : (1 + ‖kPerp‖) ^ (n + 2) * (1 + m * Real.cosh z.re) ^ (n + 2) ≤
      (1 + mPerp m kPerp * Real.cosh z.re) ^ (2 * (n + 2)) := by
    have hc_nn : 0 ≤ Real.cosh z.re := (Real.cosh_pos z.re).le
    have h1_nn : 0 ≤ 1 + m * Real.cosh z.re := add_nonneg zero_le_one (mul_nonneg hm.le hc_nn)
    have h2_nn : 0 ≤ 1 + mPerp m kPerp * Real.cosh z.re :=
      add_nonneg zero_le_one (mul_nonneg (mPerp_nonneg m kPerp) hc_nn)
    rw [← mul_pow, pow_mul]
    exact pow_le_pow_left₀ (mul_nonneg (add_nonneg zero_le_one (norm_nonneg _)) h1_nn)
      ((mul_le_mul h1 h2 h1_nn h2_nn).trans_eq (sq _).symm) (n + 2)
  have hquad : 1 + z.re ^ 2 ≤ α * (1 + m * Real.cosh z.re) := by
    have h8 := real_cosh_ge_quadratic z.re
    have hdiv : 1 + z.re ^ 2 ≤ (8 / m) * (m * Real.cosh z.re) := by
      have : (8 / m) * (m * Real.cosh z.re) = 8 * Real.cosh z.re := by field_simp [hm.ne']
      linarith [mul_le_mul_of_nonneg_left h8 hm.le]
    calc 1 + z.re ^ 2 ≤ (8 / m) * (m * Real.cosh z.re) := hdiv
      _ ≤ α * (m * Real.cosh z.re) :=
          mul_le_mul_of_nonneg_right (le_max_right _ _) (mul_nonneg hm.le (Real.cosh_pos z.re).le)
      _ ≤ α * (1 + m * Real.cosh z.re) := by gcongr; linarith
  have hpow_quad : (1 + z.re ^ 2) ^ (n + 2) ≤ α ^ (n + 2) * (1 + m * Real.cosh z.re) ^ (n + 2) := by
    rw [← mul_pow]; exact pow_le_pow_left₀ (by positivity) hquad (n + 2)
  have hcomb : (1 + ‖kPerp‖) ^ (n + 2) * (1 + z.re ^ 2) ≤
      α ^ (n + 2) * (1 + mPerp m kPerp * Real.cosh z.re) ^ (2 * (n + 2)) := by
    have hge1 : 1 + z.re ^ 2 ≤ (1 + z.re ^ 2) ^ (n + 2) :=
      le_self_pow₀ (by linarith [sq_nonneg z.re]) (by omega)
    calc (1 + ‖kPerp‖) ^ (n + 2) * (1 + z.re ^ 2)
        ≤ (1 + ‖kPerp‖) ^ (n + 2) * (1 + z.re ^ 2) ^ (n + 2) := by gcongr
      _ ≤ (1 + ‖kPerp‖) ^ (n + 2) * (α ^ (n + 2) * (1 + m * Real.cosh z.re) ^ (n + 2)) := by gcongr
      _ = α ^ (n + 2) * ((1 + ‖kPerp‖) ^ (n + 2) * (1 + m * Real.cosh z.re) ^ (n + 2)) := by ring
      _ ≤ α ^ (n + 2) * (1 + mPerp m kPerp * Real.cosh z.re) ^ (2 * (n + 2)) := by gcongr
  have hden_pos : 0 < (1 + ‖kPerp‖) ^ (n + 2) * (1 + z.re ^ 2) := by positivity
  have hle : (1 + ‖kPerp‖) ^ (n + 2) * (1 + z.re ^ 2) *
      ‖deriv (fun w => wedgeWavepacket u m f w kPerp) z‖ ≤ C₀ * α ^ (n + 2) := by
    calc (1 + ‖kPerp‖) ^ (n + 2) * (1 + z.re ^ 2) *
          ‖deriv (fun w => wedgeWavepacket u m f w kPerp) z‖
        ≤ (α ^ (n + 2) * (1 + mPerp m kPerp * Real.cosh z.re) ^ (2 * (n + 2))) *
            ‖deriv (fun w => wedgeWavepacket u m f w kPerp) z‖ :=
          mul_le_mul_of_nonneg_right hcomb (norm_nonneg _)
      _ = α ^ (n + 2) * ((1 + mPerp m kPerp * Real.cosh z.re) ^ (2 * (n + 2)) *
            ‖deriv (fun w => wedgeWavepacket u m f w kPerp) z‖) := by ring
      _ ≤ α ^ (n + 2) * C₀ := mul_le_mul_of_nonneg_left hbound0 (by positivity)
      _ = C₀ * α ^ (n + 2) := mul_comm _ _
  have hrpow : (1 + ‖kPerp‖) ^ (-((n + 2 : ℕ) : ℝ)) = ((1 + ‖kPerp‖) ^ (n + 2))⁻¹ := by
    rw [Real.rpow_neg (by positivity), Real.rpow_natCast]
  rw [hrpow, mul_assoc, ← mul_inv]
  exact (le_mul_inv_iff₀ hden_pos).mpr (by linarith)

end RapidDecayIBP

section UnruhKMS

/-- Canonical Wightman normalization `(ħ / 2) * (transverseScale (n + 1)) ^ 2`, which equals
`ħ / (4 * π)` in `1 + 1` dimensions (`n = 0`) and matches `DotProduct.Extension.unitaryWightmanField`
in all spacetime dimensions `D = n + 2`. -/
noncomputable def unruhNormFactor (n : ℕ) (ħ : ℝ) : ℝ :=
  ħ * (DotProduct.Extension.transverseScale (n + 1)) ^ 2 / 2

theorem unruhNormFactor_zero (ħ : ℝ) :
    unruhNormFactor 0 ħ = ħ / (4 * Real.pi) := by
  unfold unruhNormFactor DotProduct.Extension.transverseScale
  have h1 : -(((0 + 1 : ℕ) : ℝ)) / 2 = (-1 / 2 : ℝ) := by norm_num
  rw [h1, ← Real.rpow_natCast _ 2, ← Real.rpow_mul (by positivity)]
  norm_num
  rw [Real.rpow_neg_one]
  ring

theorem unruhNormFactor_nonneg {n : ℕ} {ħ : ℝ} (hħ : 0 ≤ ħ) : 0 ≤ unruhNormFactor n ħ := by
  unfold unruhNormFactor
  positivity

/-- Real Lorentz pullback `(Λ · f)(p) = f(Λ⁻¹ p)` on real spacetime Schwartz tests. -/
noncomputable def lorentzSchwartzReal {d : ℕ} (Λ : DotProduct.OrthochronousLorentz d) :
    𝓢(Spacetime d, ℝ) →L[ℝ] 𝓢(Spacetime d, ℝ) :=
  SchwartzMap.compCLMOfContinuousLinearEquiv ℝ Λ.symm.toContinuousLinearEquiv

@[simp]
theorem lorentzSchwartzReal_apply {d : ℕ} (Λ : DotProduct.OrthochronousLorentz d)
    (f : 𝓢(Spacetime d, ℝ)) (p : Spacetime d) :
    lorentzSchwartzReal Λ f p = f (Λ.symm p) := rfl

theorem ofRealSchwartz_lorentzSchwartzReal {d : ℕ} (Λ : DotProduct.OrthochronousLorentz d)
    (f : 𝓢(Spacetime d, ℝ)) :
    DotProduct.FeatureDensity.ofRealSchwartz (lorentzSchwartzReal Λ f) =
      DotProduct.lorentzSchwartz Λ (DotProduct.FeatureDensity.ofRealSchwartz f) := by
  ext p
  rfl

/-- Vacuum boost two-point function analytically continued to the KMS strip
`{-2π ≤ Im z ≤ 0}`:
`W_2(z) = norm * ∫ kPerp, ∫ s, star (W_f (s - star(z/2)) kPerp) * W_g (s + z/2) kPerp`. -/
noncomputable def unruhTwoPointStrip {n : ℕ} (u : MassShell.Space (n + 1)) (ħ m : ℝ)
    (f g : Spacetime (n + 1) → ℝ) (z : ℂ) : ℂ :=
  ((unruhNormFactor n ħ : ℝ) : ℂ) *
    ∫ kPerp : EuclideanSpace ℝ (Fin n), ∫ s : ℝ,
      star (wedgeWavepacket u m f ((s : ℂ) - star (z / 2)) kPerp) *
        wedgeWavepacket u m g ((s : ℂ) + z / 2) kPerp

/-- Exponential Weyl two-point strip function `exp (unruhTwoPointStrip u ħ m f g z)`. -/
noncomputable def unruhWeylStrip {n : ℕ} (u : MassShell.Space (n + 1)) (ħ m : ℝ)
    (f g : Spacetime (n + 1) → ℝ) (z : ℂ) : ℂ :=
  Complex.exp (unruhTwoPointStrip u ħ m f g z)

/-- Normalized coherent/Weyl vacuum correlation function on the KMS strip, agreeing with
`⟨W(f) Ω, U(-η) W(g) Ω⟩` at `z = η` and `⟨U(-η) W(g) Ω, W(f) Ω⟩` at `z = η - 2π i`. -/
noncomputable def unruhNormalizedWeylStrip {n : ℕ} (u : MassShell.Space (n + 1)) (ħ m : ℝ)
    (f g : Spacetime (n + 1) → ℝ) (z : ℂ) : ℂ :=
  Complex.exp (-(1 / 2 : ℂ) *
      (unruhTwoPointStrip u ħ m f f 0 + unruhTwoPointStrip u ħ m g g 0)) *
    unruhWeylStrip u ħ m f g z

/-- Accelerated Rindler proper-time two-point strip function `τ ↦ unruhTwoPointStrip ... (a * τ)`
on the thermal strip `{-2π / a ≤ Im w ≤ 0}`. -/
noncomputable def rindlerTwoPointStrip {n : ℕ} (u : MassShell.Space (n + 1)) (ħ m a : ℝ)
    (f g : Spacetime (n + 1) → ℝ) (w : ℂ) : ℂ :=
  unruhTwoPointStrip u ħ m f g ((a : ℂ) * w)

/-- Accelerated Rindler proper-time Weyl strip function. -/
noncomputable def rindlerWeylStrip {n : ℕ} (u : MassShell.Space (n + 1)) (ħ m a : ℝ)
    (f g : Spacetime (n + 1) → ℝ) (w : ℂ) : ℂ :=
  unruhWeylStrip u ħ m f g ((a : ℂ) * w)

/-- Unruh inverse temperature `β_U = 2π / a` for proper acceleration `a`. -/
noncomputable def unruhInverseTemp (a : ℝ) : ℝ := 2 * Real.pi / a

/-- Unruh temperature `T_U = a / (2π)` in natural units (`ħ = k_B = c = 1`). -/
noncomputable def unruhTemperature (a : ℝ) : ℝ := a / (2 * Real.pi)

/-- Rapidity Fourier transform (Rindler frequency mode) `∫ s, exp(-i κ s) W_f(s, k_⊥) ds`. -/
noncomputable def rindlerMode {n : ℕ} (u : MassShell.Space (n + 1)) (m : ℝ)
    (f : Spacetime (n + 1) → ℝ) (κ : ℝ) (kPerp : EuclideanSpace ℝ (Fin n)) : ℂ :=
  ∫ s : ℝ, Complex.exp (-Complex.I * (κ : ℂ) * (s : ℂ)) *
    wedgeWavepacket u m f (s : ℂ) kPerp

/-- Accelerated Rindler proper-frequency mode `rindlerMode u m f (ω / a) kPerp`. -/
noncomputable def rindlerFreqMode {n : ℕ} (u : MassShell.Space (n + 1)) (m a : ℝ)
    (f : Spacetime (n + 1) → ℝ) (ω : ℝ) (kPerp : EuclideanSpace ℝ (Fin n)) : ℂ :=
  rindlerMode u m f (ω / a) kPerp

private lemma hasDerivAt_conj_comp_conj {H : ℂ → ℂ} {H' w₀ : ℂ}
    (h : HasDerivAt H H' (star w₀)) :
    HasDerivAt (fun w => star (H (star w))) (star H') w₀ := by
  rw [hasDerivAt_iff_isLittleO_nhds_zero] at h ⊢
  have hlim : Asymptotics.IsLittleO (𝓝 (0 : ℂ))
      (fun k => H (star w₀ + k) - H (star w₀) - k • H') (fun k => k) := h
  have hcomp := hlim.comp_tendsto
    (by simpa using Complex.continuous_conj.continuousAt.tendsto (x := (0 : ℂ)))
  refine Asymptotics.isLittleO_iff.mpr fun c hc => ?_
  filter_upwards [Asymptotics.isLittleO_iff.mp hcomp hc] with k hk
  have hlhs : ‖star (H (star (w₀ + k))) - star (H (star w₀)) - k • star H'‖ =
      ‖H (star w₀ + star k) - H (star w₀) - star k • H'‖ := by
    have heq : star (H (star (w₀ + k))) - star (H (star w₀)) - k • star H' =
        star (H (star w₀ + star k) - H (star w₀) - star k • H') := by
      simp only [smul_eq_mul, star_sub, star_add, star_mul, star_star, mul_comm]
    rw [heq, norm_star]
  rw [hlhs]
  dsimp only [Function.comp_def, starRingEnd_apply] at hk
  simpa only [norm_star] using hk

private lemma mPerp_le_norm_add_abs (m : ℝ) {n : ℕ} (kPerp : EuclideanSpace ℝ (Fin n)) :
    mPerp m kPerp ≤ ‖kPerp‖ + |m| := by
  unfold mPerp
  apply (Real.sqrt_le_iff).mpr
  refine ⟨by positivity, ?_⟩
  rw [add_sq, sq_abs]
  nlinarith [norm_nonneg kPerp, abs_nonneg m]

private lemma wedgeWavepacket_joint_continuous {n : ℕ} (u : MassShell.Space (n + 1)) (m : ℝ)
    {f : Spacetime (n + 1) → ℝ} (hf_cont : Continuous f) (hf_cs : HasCompactSupport f) :
    Continuous (fun q : ℂ × EuclideanSpace ℝ (Fin n) => wedgeWavepacket u m f q.1 q.2) := by
  apply continuous_iff_continuousAt.mpr
  intro ⟨z₀, k₀⟩
  obtain ⟨R, hR⟩ := hf_cs.isBounded.subset_closedBall (0 : Spacetime (n + 1))
  let M_p : ℝ := max R 0
  have hsupp_ball : ∀ p : Spacetime (n + 1), f p ≠ 0 → ‖p‖ ≤ M_p := fun p hp => by
    have hmem := hR (subset_tsupport f hp)
    rw [Metric.mem_closedBall, dist_zero_right] at hmem
    exact hmem.trans (le_max_left _ _)
  let M_k : ℝ := (‖k₀‖ + 1) + |m|
  let C_ball : ℝ := Real.exp (M_k * (‖u‖ + 1) * M_p * Real.exp (‖z₀‖ + 1))
  let bound : Spacetime (n + 1) → ℝ := fun p => C_ball * |f p|
  have hbound_int : Integrable bound volume :=
    (continuous_const.mul (continuous_abs.comp hf_cont)).integrable_of_hasCompactSupport
      hf_cs.abs.mul_left
  let F : (ℂ × EuclideanSpace ℝ (Fin n)) → Spacetime (n + 1) → ℂ := fun q p =>
    (f p : ℂ) * Complex.exp (Complex.I *
      ((mPerp m q.2 : ℂ) * ((p.1 : ℂ) * Complex.cosh q.1 - (xPar u p : ℂ) * Complex.sinh q.1) -
        (inner ℝ q.2 (projPerp u p.2) : ℂ)))
  refine continuousAt_of_dominated (F := F) (bound := bound) ?_ ?_ hbound_int ?_
  · exact Eventually.of_forall fun q =>
      (wedgeWavepacket_integrand_continuous u m hf_cont q.1 q.2).aestronglyMeasurable
  · filter_upwards [(Metric.isOpen_ball (x := z₀) (ε := 1)).prod
        (Metric.isOpen_ball (x := k₀) (ε := 1)) |>.mem_nhds
        ⟨Metric.mem_ball_self zero_lt_one, Metric.mem_ball_self zero_lt_one⟩] with ⟨z, kPerp⟩ hzk
    have hzn : ‖z‖ ≤ ‖z₀‖ + 1 := by
      have hzlt : ‖z - z₀‖ < 1 := by simpa [Metric.mem_ball, dist_eq_norm] using hzk.1
      calc ‖z‖ = ‖(z - z₀) + z₀‖ := by rw [sub_add_cancel]
        _ ≤ ‖z - z₀‖ + ‖z₀‖ := norm_add_le _ _
        _ ≤ 1 + ‖z₀‖ := by linarith
        _ = ‖z₀‖ + 1 := add_comm _ _
    have hkn : ‖kPerp‖ ≤ ‖k₀‖ + 1 := by
      have hklt : ‖kPerp - k₀‖ < 1 := by simpa [Metric.mem_ball, dist_eq_norm] using hzk.2
      calc ‖kPerp‖ = ‖(kPerp - k₀) + k₀‖ := by rw [sub_add_cancel]
        _ ≤ ‖kPerp - k₀‖ + ‖k₀‖ := norm_add_le _ _
        _ ≤ 1 + ‖k₀‖ := by linarith
        _ = ‖k₀‖ + 1 := add_comm _ _
    have hmk : mPerp m kPerp ≤ M_k := (mPerp_le_norm_add_abs m kPerp).trans (by linarith)
    have hc : ‖Complex.cosh z‖ ≤ Real.exp (‖z₀‖ + 1) := by
      have hc1 : ‖(Complex.exp z + Complex.exp (-z)) / 2‖ ≤ Real.exp ‖z‖ := by
        have ha := abs_le.mp (Complex.abs_re_le_norm z)
        calc ‖(Complex.exp z + Complex.exp (-z)) / 2‖
            ≤ (‖Complex.exp z‖ + ‖Complex.exp (-z)‖) / 2 := by
              rw [norm_div, Complex.norm_ofNat]
              exact div_le_div_of_nonneg_right (norm_add_le _ _) (by norm_num)
          _ = (Real.exp z.re + Real.exp (-z.re)) / 2 := by
              rw [Complex.norm_exp, Complex.norm_exp, Complex.neg_re]
          _ ≤ (Real.exp ‖z‖ + Real.exp ‖z‖) / 2 := by
              gcongr
              · exact ha.2
              · linarith [ha.1]
          _ = Real.exp ‖z‖ := by ring
      exact hc1.trans (Real.exp_le_exp.mpr hzn)
    have hs : ‖Complex.sinh z‖ ≤ Real.exp (‖z₀‖ + 1) := by
      have hs1 : ‖(Complex.exp z - Complex.exp (-z)) / 2‖ ≤ Real.exp ‖z‖ := by
        have ha := abs_le.mp (Complex.abs_re_le_norm z)
        calc ‖(Complex.exp z - Complex.exp (-z)) / 2‖
            ≤ (‖Complex.exp z‖ + ‖Complex.exp (-z)‖) / 2 := by
              rw [norm_div, Complex.norm_ofNat]
              exact div_le_div_of_nonneg_right (norm_sub_le _ _) (by norm_num)
          _ = (Real.exp z.re + Real.exp (-z.re)) / 2 := by
              rw [Complex.norm_exp, Complex.norm_exp, Complex.neg_re]
          _ ≤ (Real.exp ‖z‖ + Real.exp ‖z‖) / 2 := by
              gcongr
              · exact ha.2
              · linarith [ha.1]
          _ = Real.exp ‖z‖ := by ring
      exact hs1.trans (Real.exp_le_exp.mpr hzn)
    refine ae_of_all _ fun p => ?_
    by_cases hp : f p = 0
    · simp [F, bound, hp]
    · have hp_norm : ‖p‖ ≤ M_p := hsupp_ball p hp
      have hp1 : |p.1| ≤ M_p := (norm_fst_le p).trans hp_norm
      have hp2 : ‖p.2‖ ≤ M_p := (norm_snd_le p).trans hp_norm
      have hxpar : |xPar u p| ≤ ‖u‖ * M_p :=
        (abs_real_inner_le_norm u p.2).trans (mul_le_mul_of_nonneg_left hp2 (norm_nonneg u))
      have hMp_nn : 0 ≤ M_p := (norm_nonneg p).trans hp_norm
      have hm_nn : 0 ≤ mPerp m kPerp := mPerp_nonneg m kPerp
      have hexp_re :
          (Complex.I * ((mPerp m kPerp : ℂ) * ((p.1 : ℂ) * Complex.cosh z -
            (xPar u p : ℂ) * Complex.sinh z) -
            (inner ℝ kPerp (projPerp u p.2) : ℂ))).re ≤
            M_k * (‖u‖ + 1) * M_p * Real.exp (‖z₀‖ + 1) := by
        have heq : (Complex.I * ((mPerp m kPerp : ℂ) * ((p.1 : ℂ) * Complex.cosh z -
            (xPar u p : ℂ) * Complex.sinh z) -
            (inner ℝ kPerp (projPerp u p.2) : ℂ))).re =
            -(mPerp m kPerp * (p.1 * (Complex.cosh z).im - xPar u p * (Complex.sinh z).im)) := by
          simp [Complex.mul_re, Complex.mul_im]
        rw [heq]
        calc -(mPerp m kPerp * (p.1 * (Complex.cosh z).im - xPar u p * (Complex.sinh z).im))
            ≤ |-(mPerp m kPerp * (p.1 * (Complex.cosh z).im - xPar u p * (Complex.sinh z).im))| :=
              le_abs_self _
          _ = mPerp m kPerp * |p.1 * (Complex.cosh z).im - xPar u p * (Complex.sinh z).im| := by
              rw [abs_neg, abs_mul, abs_of_nonneg hm_nn]
          _ ≤ mPerp m kPerp * (|p.1| * |(Complex.cosh z).im| + |xPar u p| * |(Complex.sinh z).im|) := by
              refine mul_le_mul_of_nonneg_left ?_ hm_nn
              calc |p.1 * (Complex.cosh z).im - xPar u p * (Complex.sinh z).im|
                  ≤ |p.1 * (Complex.cosh z).im| + |xPar u p * (Complex.sinh z).im| := abs_sub _ _
                _ = |p.1| * |(Complex.cosh z).im| + |xPar u p| * |(Complex.sinh z).im| := by
                    rw [abs_mul, abs_mul]
          _ ≤ M_k * (M_p * Real.exp (‖z₀‖ + 1) + ‖u‖ * M_p * Real.exp (‖z₀‖ + 1)) := by
              gcongr
              · exact (Complex.abs_im_le_norm _).trans hc
              · exact (Complex.abs_im_le_norm _).trans hs
          _ = M_k * (‖u‖ + 1) * M_p * Real.exp (‖z₀‖ + 1) := by ring
      calc ‖F (z, kPerp) p‖ = |f p| * ‖Complex.exp (Complex.I *
              ((mPerp m kPerp : ℂ) * ((p.1 : ℂ) * Complex.cosh z - (xPar u p : ℂ) * Complex.sinh z) -
                (inner ℝ kPerp (projPerp u p.2) : ℂ)))‖ := by
            simp [F, Complex.norm_real, Real.norm_eq_abs]
        _ ≤ |f p| * C_ball := by
            rw [Complex.norm_exp]
            exact mul_le_mul_of_nonneg_left (Real.exp_le_exp.mpr hexp_re) (abs_nonneg _)
        _ = bound p := mul_comm _ _
  · refine ae_of_all _ fun p => ?_
    dsimp [F]
    have hmc : Continuous (mPerp (n := n) m) := mPerp_continuous m
    have hx : Continuous (fun q : ℂ × EuclideanSpace ℝ (Fin n) =>
        (inner ℝ q.2 (projPerp u p.2) : ℂ)) :=
      Complex.continuous_ofReal.comp (continuous_snd.inner continuous_const)
    refine Continuous.continuousAt ?_
    refine continuous_const.mul (Complex.continuous_exp.comp (continuous_const.mul ?_))
    refine ((Complex.continuous_ofReal.comp (hmc.comp continuous_snd)).mul ?_).sub hx
    exact (continuous_const.mul (Complex.continuous_cosh.comp continuous_fst)).sub
      (continuous_const.mul (Complex.continuous_sinh.comp continuous_fst))

private noncomputable def wedgeWavepacketDeriv {n : ℕ} (u : MassShell.Space (n + 1)) (m : ℝ)
    (f : Spacetime (n + 1) → ℝ) (w : ℂ) (kPerp : EuclideanSpace ℝ (Fin n)) : ℂ :=
  Complex.I * (mPerp m kPerp : ℂ) *
    (Complex.sinh w * wedgeWavepacket u m (fun p => p.1 * f p) w kPerp -
      Complex.cosh w * wedgeWavepacket u m (fun p => xPar u p * f p) w kPerp)

private lemma wedgeWavepacketDeriv_eq_deriv {n : ℕ} (u : MassShell.Space (n + 1)) (m : ℝ)
    {f : Spacetime (n + 1) → ℝ} (hf_cont : Continuous f) (hf_cs : HasCompactSupport f)
    (w : ℂ) (kPerp : EuclideanSpace ℝ (Fin n)) :
    wedgeWavepacketDeriv u m f w kPerp = deriv (fun z => wedgeWavepacket u m f z kPerp) w :=
  (wedgeWavepacket_hasDerivAt u m hf_cont hf_cs w kPerp).deriv.symm

private lemma wedgeWavepacketDeriv_joint_continuous {n : ℕ} (u : MassShell.Space (n + 1)) (m : ℝ)
    {f : Spacetime (n + 1) → ℝ} (hf_cont : Continuous f) (hf_cs : HasCompactSupport f) :
    Continuous (fun q : ℂ × EuclideanSpace ℝ (Fin n) => wedgeWavepacketDeriv u m f q.1 q.2) := by
  unfold wedgeWavepacketDeriv
  have hc1 : Continuous (fun q : ℂ × EuclideanSpace ℝ (Fin n) =>
      wedgeWavepacket u m (fun p => p.1 * f p) q.1 q.2) :=
    wedgeWavepacket_joint_continuous u m (continuous_fst.mul hf_cont) hf_cs.mul_left
  have hc2 : Continuous (fun q : ℂ × EuclideanSpace ℝ (Fin n) =>
      wedgeWavepacket u m (fun p => xPar u p * f p) q.1 q.2) := by
    have hcont2 : Continuous (fun p : Spacetime (n + 1) => xPar u p * f p) := by
      unfold xPar; exact (continuous_const.inner continuous_snd).mul hf_cont
    exact wedgeWavepacket_joint_continuous u m hcont2 hf_cs.mul_left
  have hmc : Continuous (fun q : ℂ × EuclideanSpace ℝ (Fin n) => (mPerp m q.2 : ℂ)) :=
    Complex.continuous_ofReal.comp ((mPerp_continuous m).comp continuous_snd)
  refine (continuous_const.mul hmc).mul ?_
  exact ((Complex.continuous_sinh.comp continuous_fst).mul hc1).sub
    ((Complex.continuous_cosh.comp continuous_fst).mul hc2)

private lemma inv_one_add_shift_sq_le (x t : ℝ) :
    (1 + (x + t) ^ 2)⁻¹ ≤ 2 * (1 + t ^ 2) * (1 + x ^ 2)⁻¹ := by
  have h1 : 1 + x ^ 2 ≤ 2 * (1 + t ^ 2) * (1 + (x + t) ^ 2) := by
    nlinarith [sq_nonneg t, sq_nonneg (x + t), sq_nonneg (x + 2 * t)]
  have hpos1 : 0 < 1 + (x + t) ^ 2 := by positivity
  have hpos2 : 0 < 1 + x ^ 2 := by positivity
  have hdiv : (1 + (x + t) ^ 2)⁻¹ * (1 + x ^ 2) ≤ 2 * (1 + t ^ 2) := by
    rw [inv_mul_le_iff₀ hpos1]
    linarith
  calc (1 + (x + t) ^ 2)⁻¹
      = (1 + (x + t) ^ 2)⁻¹ * (1 + x ^ 2) * (1 + x ^ 2)⁻¹ := by
          field_simp [hpos2.ne']
    _ ≤ (2 * (1 + t ^ 2)) * (1 + x ^ 2)⁻¹ :=
        mul_le_mul_of_nonneg_right hdiv (inv_nonneg.mpr hpos2.le)

private lemma unruhIntegrand_strip_bounds {n : ℕ} (u : MassShell.Space (n + 1)) (hu : ‖u‖ = 1)
    {m : ℝ} (hm : 0 < m)
    {f g : 𝓢(Spacetime (n + 1), ℝ)} (hf_cs : HasCompactSupport f) (hg_cs : HasCompactSupport g)
    (hf_w : tsupport (f : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u)
    (hg_w : tsupport (g : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u) :
    ∃ Cf Cg Cdf Cdg : ℝ, 0 ≤ Cf ∧ 0 ≤ Cg ∧ 0 ≤ Cdf ∧ 0 ≤ Cdg ∧
      ∀ {z : ℂ}, z.im ∈ Set.Icc (-2 * Real.pi) 0 →
        ∀ (kPerp : EuclideanSpace ℝ (Fin n)) (s : ℝ),
          ‖wedgeWavepacket u m f ((s : ℂ) - star (z / 2)) kPerp‖ ≤
            Cf * (1 + ‖kPerp‖) ^ (-((n + 2 : ℕ) : ℝ)) * (1 + (s - z.re / 2) ^ 2)⁻¹ ∧
          ‖wedgeWavepacket u m g ((s : ℂ) + z / 2) kPerp‖ ≤
            Cg * (1 + ‖kPerp‖) ^ (-((n + 2 : ℕ) : ℝ)) * (1 + (s + z.re / 2) ^ 2)⁻¹ ∧
          ‖wedgeWavepacketDeriv u m f ((s : ℂ) - star (z / 2)) kPerp‖ ≤
            Cdf * (1 + ‖kPerp‖) ^ (-((n + 2 : ℕ) : ℝ)) * (1 + (s - z.re / 2) ^ 2)⁻¹ ∧
          ‖wedgeWavepacketDeriv u m g ((s : ℂ) + z / 2) kPerp‖ ≤
            Cdg * (1 + ‖kPerp‖) ^ (-((n + 2 : ℕ) : ℝ)) * (1 + (s + z.re / 2) ^ 2)⁻¹ := by
  obtain ⟨Cf, hCf, hBf⟩ := wedgeWavepacket_factor_decay_bound u hu hm hf_cs hf_w
  obtain ⟨Cg, hCg, hBg⟩ := wedgeWavepacket_factor_decay_bound u hu hm hg_cs hg_w
  obtain ⟨Cdf, hCdf, hBdf⟩ := wedgeWavepacket_deriv_decay_bound u hu hm hf_cs hf_w
  obtain ⟨Cdg, hCdg, hBdg⟩ := wedgeWavepacket_deriv_decay_bound u hu hm hg_cs hg_w
  refine ⟨Cf, Cg, Cdf, Cdg, hCf, hCg, hCdf, hCdg, fun {z} hz kPerp s => ?_⟩
  have h1 : ((s : ℂ) - star (z / 2)).im ∈ Set.Icc (-Real.pi) 0 := by
    rw [Set.mem_Icc, Complex.sub_im, Complex.ofReal_im, Complex.star_def, Complex.conj_im,
      Complex.div_ofNat_im]
    exact ⟨by linarith [hz.1], by linarith [hz.2]⟩
  have h2 : ((s : ℂ) + z / 2).im ∈ Set.Icc (-Real.pi) 0 := by
    rw [Set.mem_Icc, Complex.add_im, Complex.ofReal_im, Complex.div_ofNat_im]
    exact ⟨by linarith [hz.1], by linarith [hz.2]⟩
  have hre1 : ((s : ℂ) - star (z / 2)).re = s - z.re / 2 := by
    rw [Complex.sub_re, Complex.ofReal_re, Complex.star_def, Complex.conj_re, Complex.div_ofNat_re]
  have hre2 : ((s : ℂ) + z / 2).re = s + z.re / 2 := by
    rw [Complex.add_re, Complex.ofReal_re, Complex.div_ofNat_re]
  refine ⟨?_, ?_, ?_, ?_⟩
  · simpa only [hre1] using hBf h1 kPerp
  · simpa only [hre2] using hBg h2 kPerp
  · rw [wedgeWavepacketDeriv_eq_deriv u m f.continuous hf_cs]
    simpa only [hre1] using hBdf h1 kPerp
  · rw [wedgeWavepacketDeriv_eq_deriv u m g.continuous hg_cs]
    simpa only [hre2] using hBdg h2 kPerp

private noncomputable def unruhIntegrand {n : ℕ} (u : MassShell.Space (n + 1)) (m : ℝ)
    (f g : Spacetime (n + 1) → ℝ) (z : ℂ) (q : EuclideanSpace ℝ (Fin n) × ℝ) : ℂ :=
  star (wedgeWavepacket u m f ((q.2 : ℂ) - star (z / 2)) q.1) *
    wedgeWavepacket u m g ((q.2 : ℂ) + z / 2) q.1

private noncomputable def unruhIntegrandDeriv {n : ℕ} (u : MassShell.Space (n + 1)) (m : ℝ)
    (f g : Spacetime (n + 1) → ℝ) (z : ℂ) (q : EuclideanSpace ℝ (Fin n) × ℝ) : ℂ :=
  (-(1 / 2 : ℂ) * star (wedgeWavepacketDeriv u m f ((q.2 : ℂ) - star (z / 2)) q.1)) *
    wedgeWavepacket u m g ((q.2 : ℂ) + z / 2) q.1 +
  star (wedgeWavepacket u m f ((q.2 : ℂ) - star (z / 2)) q.1) *
    ((1 / 2 : ℂ) * wedgeWavepacketDeriv u m g ((q.2 : ℂ) + z / 2) q.1)

private lemma unruhIntegrand_continuous_q {n : ℕ} (u : MassShell.Space (n + 1)) (m : ℝ)
    {f g : Spacetime (n + 1) → ℝ} (hf_cont : Continuous f) (hf_cs : HasCompactSupport f)
    (hg_cont : Continuous g) (hg_cs : HasCompactSupport g) (z : ℂ) :
    Continuous (unruhIntegrand u m f g z) := by
  unfold unruhIntegrand
  have hf_jc := wedgeWavepacket_joint_continuous u m hf_cont hf_cs
  have hg_jc := wedgeWavepacket_joint_continuous u m hg_cont hg_cs
  fun_prop

private lemma unruhIntegrand_continuous_z {n : ℕ} (u : MassShell.Space (n + 1)) (m : ℝ)
    {f g : Spacetime (n + 1) → ℝ} (hf_cont : Continuous f) (hf_cs : HasCompactSupport f)
    (hg_cont : Continuous g) (hg_cs : HasCompactSupport g)
    (q : EuclideanSpace ℝ (Fin n) × ℝ) :
    Continuous (fun z : ℂ => unruhIntegrand u m f g z q) := by
  unfold unruhIntegrand
  have hf_d := (wedgeWavepacket_differentiable u m hf_cont hf_cs q.1).continuous
  have hg_d := (wedgeWavepacket_differentiable u m hg_cont hg_cs q.1).continuous
  have h1 : Continuous (fun z : ℂ => (q.2 : ℂ) - star (z / 2)) :=
    continuous_const.sub (continuous_star.comp (continuous_id.div_const 2))
  have h2 : Continuous (fun z : ℂ => (q.2 : ℂ) + z / 2) :=
    continuous_const.add (continuous_id.div_const 2)
  have hA : Continuous (fun z : ℂ => star (wedgeWavepacket u m f ((q.2 : ℂ) - star (z / 2)) q.1)) :=
    continuous_star.comp (hf_d.comp h1)
  have hB : Continuous (fun z : ℂ => wedgeWavepacket u m g ((q.2 : ℂ) + z / 2) q.1) :=
    hg_d.comp h2
  exact hA.mul hB

private lemma unruhIntegrandDeriv_continuous_q {n : ℕ} (u : MassShell.Space (n + 1)) (m : ℝ)
    {f g : Spacetime (n + 1) → ℝ} (hf_cont : Continuous f) (hf_cs : HasCompactSupport f)
    (hg_cont : Continuous g) (hg_cs : HasCompactSupport g) (z : ℂ) :
    Continuous (unruhIntegrandDeriv u m f g z) := by
  unfold unruhIntegrandDeriv
  have hf_jc := wedgeWavepacket_joint_continuous u m hf_cont hf_cs
  have hg_jc := wedgeWavepacket_joint_continuous u m hg_cont hg_cs
  have hdf_jc := wedgeWavepacketDeriv_joint_continuous u m hf_cont hf_cs
  have hdg_jc := wedgeWavepacketDeriv_joint_continuous u m hg_cont hg_cs
  fun_prop

private lemma unruhIntegrand_hasDerivAt {n : ℕ} (u : MassShell.Space (n + 1)) (m : ℝ)
    {f g : Spacetime (n + 1) → ℝ} (hf_cont : Continuous f) (hf_cs : HasCompactSupport f)
    (hg_cont : Continuous g) (hg_cs : HasCompactSupport g)
    (z : ℂ) (q : EuclideanSpace ℝ (Fin n) × ℝ) :
    HasDerivAt (fun w => unruhIntegrand u m f g w q) (unruhIntegrandDeriv u m f g z q) z := by
  have hd1_raw : HasDerivAt (fun w => wedgeWavepacket u m f w q.1)
      (wedgeWavepacketDeriv u m f ((q.2 : ℂ) - star (z / 2)) q.1) (star ((q.2 : ℂ) - z / 2)) := by
    have hstar : star ((q.2 : ℂ) - z / 2) = (q.2 : ℂ) - star (z / 2) := by
      rw [star_sub, Complex.star_def, Complex.conj_ofReal, ← Complex.star_def]
    rw [hstar]
    unfold wedgeWavepacketDeriv
    exact wedgeWavepacket_hasDerivAt u m hf_cont hf_cs ((q.2 : ℂ) - star (z / 2)) q.1
  have hd1_conj := hasDerivAt_conj_comp_conj hd1_raw
  have hd_aff1 : HasDerivAt (fun v : ℂ => (q.2 : ℂ) - v / 2) (-(1 / 2 : ℂ)) z :=
    (((hasDerivAt_id' z).div_const (2 : ℂ)).const_sub (q.2 : ℂ)).congr_deriv (by ring)
  have hd1 : HasDerivAt (fun v : ℂ => star (wedgeWavepacket u m f ((q.2 : ℂ) - star (v / 2)) q.1))
      (-(1 / 2 : ℂ) * star (wedgeWavepacketDeriv u m f ((q.2 : ℂ) - star (z / 2)) q.1)) z := by
    have hc := (hd1_conj.comp z hd_aff1).congr_deriv (mul_comm _ _)
    refine hc.congr_of_eventuallyEq (Eventually.of_forall fun v => ?_)
    dsimp [Function.comp_def]
    rw [map_sub, Complex.conj_ofReal]
  have hd2_raw : HasDerivAt (fun w => wedgeWavepacket u m g w q.1)
      (wedgeWavepacketDeriv u m g ((q.2 : ℂ) + z / 2) q.1) ((q.2 : ℂ) + z / 2) := by
    unfold wedgeWavepacketDeriv
    exact wedgeWavepacket_hasDerivAt u m hg_cont hg_cs ((q.2 : ℂ) + z / 2) q.1
  have hd_aff2 : HasDerivAt (fun v : ℂ => (q.2 : ℂ) + v / 2) (1 / 2 : ℂ) z :=
    (((hasDerivAt_id' z).div_const (2 : ℂ)).const_add (q.2 : ℂ)).congr_deriv (by ring)
  have hd2 : HasDerivAt (fun v : ℂ => wedgeWavepacket u m g ((q.2 : ℂ) + v / 2) q.1)
      ((1 / 2 : ℂ) * wedgeWavepacketDeriv u m g ((q.2 : ℂ) + z / 2) q.1) z := by
    simpa only [Function.comp_def] using (hd2_raw.comp z hd_aff2).congr_deriv (mul_comm _ _)
  unfold unruhIntegrand unruhIntegrandDeriv
  exact hd1.mul hd2

private lemma unruhIntegrand_prod_integrable {n : ℕ} (u : MassShell.Space (n + 1)) (hu : ‖u‖ = 1)
    {m : ℝ} (hm : 0 < m)
    {f g : 𝓢(Spacetime (n + 1), ℝ)} (hf_cs : HasCompactSupport f) (hg_cs : HasCompactSupport g)
    (hf_w : tsupport (f : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u)
    (hg_w : tsupport (g : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u)
    {z : ℂ} (hz : z.im ∈ Set.Icc (-2 * Real.pi) 0) :
    Integrable (unruhIntegrand u m f g z) (volume.prod volume) := by
  obtain ⟨Cf, Cg, _, _, hCf, hCg, _, _, hB⟩ :=
    unruhIntegrand_strip_bounds u hu hm hf_cs hg_cs hf_w hg_w
  let dom : EuclideanSpace ℝ (Fin n) × ℝ → ℝ := fun q =>
    (Cf * Cg * (2 * (1 + (z.re / 2) ^ 2))) *
      ((1 + ‖q.1‖) ^ (-((n + 2 : ℕ) : ℝ)) * (1 + q.2 ^ 2)⁻¹)
  have hdom_k : Integrable (fun k : EuclideanSpace ℝ (Fin n) =>
      (1 + ‖k‖) ^ (-((n + 2 : ℕ) : ℝ))) volume := by
    apply integrable_one_add_norm
    rw [finrank_euclideanSpace_fin]
    exact_mod_cast (by omega : n < n + 2)
  have hdom_int : Integrable dom (volume.prod volume) :=
    (hdom_k.mul_prod integrable_inv_one_add_sq).const_mul _
  have hcont : Continuous (unruhIntegrand u m f g z) :=
    unruhIntegrand_continuous_q u m f.continuous hf_cs g.continuous hg_cs z
  refine hdom_int.mono' hcont.aestronglyMeasurable (ae_of_all _ fun ⟨kPerp, s⟩ => ?_)
  obtain ⟨hf_b, hg_b, _, _⟩ := hB hz kPerp s
  have h1_le1 : (1 + (s - z.re / 2) ^ 2)⁻¹ ≤ 1 :=
    inv_le_one_of_one_le₀ (by linarith [sq_nonneg (s - z.re / 2)])
  have hnk_le1 : (1 + ‖kPerp‖) ^ (-((n + 2 : ℕ) : ℝ)) ≤ 1 := by
    rw [Real.rpow_neg (by positivity), Real.rpow_natCast]
    exact inv_le_one_of_one_le₀ (one_le_pow₀ (by linarith [norm_nonneg kPerp]))
  have hf_b' : ‖wedgeWavepacket u m f ((s : ℂ) - star (z / 2)) kPerp‖ ≤
      Cf * (1 + ‖kPerp‖) ^ (-((n + 2 : ℕ) : ℝ)) := by
    calc ‖wedgeWavepacket u m f ((s : ℂ) - star (z / 2)) kPerp‖
        ≤ Cf * (1 + ‖kPerp‖) ^ (-((n + 2 : ℕ) : ℝ)) * (1 + (s - z.re / 2) ^ 2)⁻¹ := hf_b
      _ ≤ Cf * (1 + ‖kPerp‖) ^ (-((n + 2 : ℕ) : ℝ)) * 1 := by gcongr
      _ = Cf * (1 + ‖kPerp‖) ^ (-((n + 2 : ℕ) : ℝ)) := mul_one _
  have hg_b' : ‖wedgeWavepacket u m g ((s : ℂ) + z / 2) kPerp‖ ≤
      Cg * (2 * (1 + (z.re / 2) ^ 2) * (1 + s ^ 2)⁻¹) := by
    calc ‖wedgeWavepacket u m g ((s : ℂ) + z / 2) kPerp‖
        ≤ Cg * (1 + ‖kPerp‖) ^ (-((n + 2 : ℕ) : ℝ)) * (1 + (s + z.re / 2) ^ 2)⁻¹ := hg_b
      _ ≤ Cg * 1 * (1 + (s + z.re / 2) ^ 2)⁻¹ := by gcongr
      _ = Cg * (1 + (s + z.re / 2) ^ 2)⁻¹ := by ring
      _ ≤ Cg * (2 * (1 + (z.re / 2) ^ 2) * (1 + s ^ 2)⁻¹) := by
          gcongr; exact inv_one_add_shift_sq_le s (z.re / 2)
  change ‖star (wedgeWavepacket u m f ((s : ℂ) - star (z / 2)) kPerp) *
      wedgeWavepacket u m g ((s : ℂ) + z / 2) kPerp‖ ≤ dom (kPerp, s)
  rw [norm_mul, norm_star]
  calc ‖wedgeWavepacket u m f ((s : ℂ) - star (z / 2)) kPerp‖ *
        ‖wedgeWavepacket u m g ((s : ℂ) + z / 2) kPerp‖
      ≤ (Cf * (1 + ‖kPerp‖) ^ (-((n + 2 : ℕ) : ℝ))) *
          (Cg * (2 * (1 + (z.re / 2) ^ 2) * (1 + s ^ 2)⁻¹)) :=
        mul_le_mul hf_b' hg_b' (norm_nonneg _) (by positivity)
    _ = dom (kPerp, s) := by dsimp [dom]; ring

private lemma unruhTwoPointStrip_eq_prod_integral {n : ℕ} (u : MassShell.Space (n + 1)) (hu : ‖u‖ = 1)
    (ħ : ℝ) {m : ℝ} (hm : 0 < m)
    {f g : 𝓢(Spacetime (n + 1), ℝ)} (hf_cs : HasCompactSupport f) (hg_cs : HasCompactSupport g)
    (hf_w : tsupport (f : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u)
    (hg_w : tsupport (g : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u)
    {z : ℂ} (hz : z.im ∈ Set.Icc (-2 * Real.pi) 0) :
    unruhTwoPointStrip u ħ m f g z =
      ((unruhNormFactor n ħ : ℝ) : ℂ) *
        ∫ q : EuclideanSpace ℝ (Fin n) × ℝ, unruhIntegrand u m f g z q := by
  unfold unruhTwoPointStrip unruhIntegrand
  congr 1
  exact (integral_prod _ (unruhIntegrand_prod_integrable u hu hm hf_cs hg_cs hf_w hg_w hz)).symm

private lemma unruhIntegrand_ball_bound {n : ℕ} (u : MassShell.Space (n + 1)) (m : ℝ)
    {f g : Spacetime (n + 1) → ℝ} {Cf Cg : ℝ} (hCf : 0 ≤ Cf) (hCg : 0 ≤ Cg)
    (hB : ∀ {z : ℂ}, z.im ∈ Set.Icc (-2 * Real.pi) 0 →
      ∀ (kPerp : EuclideanSpace ℝ (Fin n)) (s : ℝ),
        ‖wedgeWavepacket u m f ((s : ℂ) - star (z / 2)) kPerp‖ ≤
          Cf * (1 + ‖kPerp‖) ^ (-((n + 2 : ℕ) : ℝ)) * (1 + (s - z.re / 2) ^ 2)⁻¹ ∧
        ‖wedgeWavepacket u m g ((s : ℂ) + z / 2) kPerp‖ ≤
          Cg * (1 + ‖kPerp‖) ^ (-((n + 2 : ℕ) : ℝ)) * (1 + (s + z.re / 2) ^ 2)⁻¹)
    {z₀ z : ℂ} (hzb : z ∈ Metric.ball z₀ 1) (hzs : z.im ∈ Set.Icc (-2 * Real.pi) 0)
    (q : EuclideanSpace ℝ (Fin n) × ℝ) :
    ‖unruhIntegrand u m f g z q‖ ≤ (Cf * Cg * (2 * (1 + (‖z₀‖ + 1) ^ 2))) *
      ((1 + ‖q.1‖) ^ (-((n + 2 : ℕ) : ℝ)) * (1 + q.2 ^ 2)⁻¹) := by
  rcases q with ⟨kPerp, s⟩
  obtain ⟨hf_b, hg_b⟩ := hB hzs kPerp s
  have h1_le1 : (1 + (s - z.re / 2) ^ 2)⁻¹ ≤ 1 :=
    inv_le_one_of_one_le₀ (by linarith [sq_nonneg (s - z.re / 2)])
  have hnk_le1 : (1 + ‖kPerp‖) ^ (-((n + 2 : ℕ) : ℝ)) ≤ 1 := by
    rw [Real.rpow_neg (by positivity), Real.rpow_natCast]
    exact inv_le_one_of_one_le₀ (one_le_pow₀ (by linarith [norm_nonneg kPerp]))
  have hf_b' : ‖wedgeWavepacket u m f ((s : ℂ) - star (z / 2)) kPerp‖ ≤
      Cf * (1 + ‖kPerp‖) ^ (-((n + 2 : ℕ) : ℝ)) :=
    hf_b.trans (by simpa only [mul_one] using mul_le_mul_of_nonneg_left h1_le1 (by positivity))
  have hzr : (z.re / 2) ^ 2 ≤ (‖z₀‖ + 1) ^ 2 := by
    have hlt : ‖z - z₀‖ < 1 := by simpa [Metric.mem_ball, dist_eq_norm] using hzb
    have hzn : ‖z‖ ≤ ‖z₀‖ + 1 := by
      calc ‖z‖ = ‖(z - z₀) + z₀‖ := by rw [sub_add_cancel]
        _ ≤ ‖z - z₀‖ + ‖z₀‖ := norm_add_le _ _
        _ ≤ 1 + ‖z₀‖ := by linarith
        _ = ‖z₀‖ + 1 := add_comm _ _
    have habs : |z.re / 2| ≤ ‖z₀‖ + 1 := by
      rw [abs_div, abs_two]
      calc |z.re| / 2 ≤ |z.re| := div_le_self (abs_nonneg _) (by norm_num)
        _ ≤ ‖z‖ := Complex.abs_re_le_norm z
        _ ≤ ‖z₀‖ + 1 := hzn
    rw [← sq_abs (z.re / 2)]
    exact sq_le_sq' (by linarith [abs_nonneg (z.re / 2)]) habs
  have hg_b' : ‖wedgeWavepacket u m g ((s : ℂ) + z / 2) kPerp‖ ≤
      Cg * (2 * (1 + (‖z₀‖ + 1) ^ 2) * (1 + s ^ 2)⁻¹) := by
    calc ‖wedgeWavepacket u m g ((s : ℂ) + z / 2) kPerp‖
        ≤ Cg * (1 + ‖kPerp‖) ^ (-((n + 2 : ℕ) : ℝ)) * (1 + (s + z.re / 2) ^ 2)⁻¹ := hg_b
      _ ≤ Cg * 1 * (1 + (s + z.re / 2) ^ 2)⁻¹ := by gcongr
      _ = Cg * (1 + (s + z.re / 2) ^ 2)⁻¹ := by ring
      _ ≤ Cg * (2 * (1 + (z.re / 2) ^ 2) * (1 + s ^ 2)⁻¹) := by
          gcongr; exact inv_one_add_shift_sq_le s (z.re / 2)
      _ ≤ Cg * (2 * (1 + (‖z₀‖ + 1) ^ 2) * (1 + s ^ 2)⁻¹) := by gcongr
  unfold unruhIntegrand
  rw [norm_mul, norm_star]
  calc ‖wedgeWavepacket u m f ((s : ℂ) - star (z / 2)) kPerp‖ *
        ‖wedgeWavepacket u m g ((s : ℂ) + z / 2) kPerp‖
      ≤ (Cf * (1 + ‖kPerp‖) ^ (-((n + 2 : ℕ) : ℝ))) *
          (Cg * (2 * (1 + (‖z₀‖ + 1) ^ 2) * (1 + s ^ 2)⁻¹)) :=
        mul_le_mul hf_b' hg_b' (norm_nonneg _) (by positivity)
    _ = _ := by ring

private lemma unruhIntegrandDeriv_ball_bound {n : ℕ} (u : MassShell.Space (n + 1)) (m : ℝ)
    {f g : Spacetime (n + 1) → ℝ} {Cf Cg Cdf Cdg : ℝ}
    (hCf : 0 ≤ Cf) (hCg : 0 ≤ Cg) (hCdf : 0 ≤ Cdf) (hCdg : 0 ≤ Cdg)
    (hB : ∀ {z : ℂ}, z.im ∈ Set.Icc (-2 * Real.pi) 0 →
      ∀ (kPerp : EuclideanSpace ℝ (Fin n)) (s : ℝ),
        ‖wedgeWavepacket u m f ((s : ℂ) - star (z / 2)) kPerp‖ ≤
          Cf * (1 + ‖kPerp‖) ^ (-((n + 2 : ℕ) : ℝ)) * (1 + (s - z.re / 2) ^ 2)⁻¹ ∧
        ‖wedgeWavepacket u m g ((s : ℂ) + z / 2) kPerp‖ ≤
          Cg * (1 + ‖kPerp‖) ^ (-((n + 2 : ℕ) : ℝ)) * (1 + (s + z.re / 2) ^ 2)⁻¹ ∧
        ‖wedgeWavepacketDeriv u m f ((s : ℂ) - star (z / 2)) kPerp‖ ≤
          Cdf * (1 + ‖kPerp‖) ^ (-((n + 2 : ℕ) : ℝ)) * (1 + (s - z.re / 2) ^ 2)⁻¹ ∧
        ‖wedgeWavepacketDeriv u m g ((s : ℂ) + z / 2) kPerp‖ ≤
          Cdg * (1 + ‖kPerp‖) ^ (-((n + 2 : ℕ) : ℝ)) * (1 + (s + z.re / 2) ^ 2)⁻¹)
    {z₀ z : ℂ} (hzb : z ∈ Metric.ball z₀ 1) (hzs : z.im ∈ Set.Icc (-2 * Real.pi) 0)
    (q : EuclideanSpace ℝ (Fin n) × ℝ) :
    ‖unruhIntegrandDeriv u m f g z q‖ ≤ ((Cdf * Cg + Cf * Cdg) * (1 + (‖z₀‖ + 1) ^ 2)) *
      ((1 + ‖q.1‖) ^ (-((n + 2 : ℕ) : ℝ)) * (1 + q.2 ^ 2)⁻¹) := by
  rcases q with ⟨kPerp, s⟩
  obtain ⟨hf_b, hg_b, hdf_b, hdg_b⟩ := hB hzs kPerp s
  have h1_le1 : (1 + (s - z.re / 2) ^ 2)⁻¹ ≤ 1 :=
    inv_le_one_of_one_le₀ (by linarith [sq_nonneg (s - z.re / 2)])
  have hnk_le1 : (1 + ‖kPerp‖) ^ (-((n + 2 : ℕ) : ℝ)) ≤ 1 := by
    rw [Real.rpow_neg (by positivity), Real.rpow_natCast]
    exact inv_le_one_of_one_le₀ (one_le_pow₀ (by linarith [norm_nonneg kPerp]))
  have hzr : (z.re / 2) ^ 2 ≤ (‖z₀‖ + 1) ^ 2 := by
    have hlt : ‖z - z₀‖ < 1 := by simpa [Metric.mem_ball, dist_eq_norm] using hzb
    have hzn : ‖z‖ ≤ ‖z₀‖ + 1 := by
      calc ‖z‖ = ‖(z - z₀) + z₀‖ := by rw [sub_add_cancel]
        _ ≤ ‖z - z₀‖ + ‖z₀‖ := norm_add_le _ _
        _ ≤ 1 + ‖z₀‖ := by linarith
        _ = ‖z₀‖ + 1 := add_comm _ _
    have habs : |z.re / 2| ≤ ‖z₀‖ + 1 := by
      rw [abs_div, abs_two]
      calc |z.re| / 2 ≤ |z.re| := div_le_self (abs_nonneg _) (by norm_num)
        _ ≤ ‖z‖ := Complex.abs_re_le_norm z
        _ ≤ ‖z₀‖ + 1 := hzn
    rw [← sq_abs (z.re / 2)]
    exact sq_le_sq' (by linarith [abs_nonneg (z.re / 2)]) habs
  have hf_b' : ‖wedgeWavepacket u m f ((s : ℂ) - star (z / 2)) kPerp‖ ≤
      Cf * (1 + ‖kPerp‖) ^ (-((n + 2 : ℕ) : ℝ)) :=
    hf_b.trans (by simpa only [mul_one] using mul_le_mul_of_nonneg_left h1_le1 (by positivity))
  have hdf_b' : ‖wedgeWavepacketDeriv u m f ((s : ℂ) - star (z / 2)) kPerp‖ ≤
      Cdf * (1 + ‖kPerp‖) ^ (-((n + 2 : ℕ) : ℝ)) :=
    hdf_b.trans (by simpa only [mul_one] using mul_le_mul_of_nonneg_left h1_le1 (by positivity))
  have hg_b' : ‖wedgeWavepacket u m g ((s : ℂ) + z / 2) kPerp‖ ≤
      Cg * (2 * (1 + (‖z₀‖ + 1) ^ 2) * (1 + s ^ 2)⁻¹) := by
    calc ‖wedgeWavepacket u m g ((s : ℂ) + z / 2) kPerp‖
        ≤ Cg * (1 + ‖kPerp‖) ^ (-((n + 2 : ℕ) : ℝ)) * (1 + (s + z.re / 2) ^ 2)⁻¹ := hg_b
      _ ≤ Cg * 1 * (1 + (s + z.re / 2) ^ 2)⁻¹ := by gcongr
      _ = Cg * (1 + (s + z.re / 2) ^ 2)⁻¹ := by ring
      _ ≤ Cg * (2 * (1 + (z.re / 2) ^ 2) * (1 + s ^ 2)⁻¹) := by
          gcongr; exact inv_one_add_shift_sq_le s (z.re / 2)
      _ ≤ Cg * (2 * (1 + (‖z₀‖ + 1) ^ 2) * (1 + s ^ 2)⁻¹) := by gcongr
  have hdg_b' : ‖wedgeWavepacketDeriv u m g ((s : ℂ) + z / 2) kPerp‖ ≤
      Cdg * (2 * (1 + (‖z₀‖ + 1) ^ 2) * (1 + s ^ 2)⁻¹) := by
    calc ‖wedgeWavepacketDeriv u m g ((s : ℂ) + z / 2) kPerp‖
        ≤ Cdg * (1 + ‖kPerp‖) ^ (-((n + 2 : ℕ) : ℝ)) * (1 + (s + z.re / 2) ^ 2)⁻¹ := hdg_b
      _ ≤ Cdg * 1 * (1 + (s + z.re / 2) ^ 2)⁻¹ := by gcongr
      _ = Cdg * (1 + (s + z.re / 2) ^ 2)⁻¹ := by ring
      _ ≤ Cdg * (2 * (1 + (z.re / 2) ^ 2) * (1 + s ^ 2)⁻¹) := by
          gcongr; exact inv_one_add_shift_sq_le s (z.re / 2)
      _ ≤ Cdg * (2 * (1 + (‖z₀‖ + 1) ^ 2) * (1 + s ^ 2)⁻¹) := by gcongr
  have hhalf : ‖-(1 / 2 : ℂ)‖ = 1 / 2 ∧ ‖(1 / 2 : ℂ)‖ = 1 / 2 := by
    rw [norm_neg]; norm_num
  have hT1 : ‖(-(1 / 2 : ℂ) * star (wedgeWavepacketDeriv u m f ((s : ℂ) - star (z / 2)) kPerp)) *
        wedgeWavepacket u m g ((s : ℂ) + z / 2) kPerp‖ ≤
      (Cdf * Cg * (1 + (‖z₀‖ + 1) ^ 2)) *
        ((1 + ‖kPerp‖) ^ (-((n + 2 : ℕ) : ℝ)) * (1 + s ^ 2)⁻¹) := by
    rw [norm_mul, norm_mul, hhalf.1, norm_star]
    calc (1 / 2 : ℝ) * ‖wedgeWavepacketDeriv u m f ((s : ℂ) - star (z / 2)) kPerp‖ *
          ‖wedgeWavepacket u m g ((s : ℂ) + z / 2) kPerp‖
        ≤ (1 / 2 : ℝ) * (Cdf * (1 + ‖kPerp‖) ^ (-((n + 2 : ℕ) : ℝ))) *
            (Cg * (2 * (1 + (‖z₀‖ + 1) ^ 2) * (1 + s ^ 2)⁻¹)) := by
          gcongr
      _ = _ := by ring
  have hT2 : ‖star (wedgeWavepacket u m f ((s : ℂ) - star (z / 2)) kPerp) *
        ((1 / 2 : ℂ) * wedgeWavepacketDeriv u m g ((s : ℂ) + z / 2) kPerp)‖ ≤
      (Cf * Cdg * (1 + (‖z₀‖ + 1) ^ 2)) *
        ((1 + ‖kPerp‖) ^ (-((n + 2 : ℕ) : ℝ)) * (1 + s ^ 2)⁻¹) := by
    rw [norm_mul, norm_mul, hhalf.2, norm_star]
    calc ‖wedgeWavepacket u m f ((s : ℂ) - star (z / 2)) kPerp‖ *
          ((1 / 2 : ℝ) * ‖wedgeWavepacketDeriv u m g ((s : ℂ) + z / 2) kPerp‖)
        ≤ (Cf * (1 + ‖kPerp‖) ^ (-((n + 2 : ℕ) : ℝ))) *
            ((1 / 2 : ℝ) * (Cdg * (2 * (1 + (‖z₀‖ + 1) ^ 2) * (1 + s ^ 2)⁻¹))) := by
          gcongr
      _ = _ := by ring
  unfold unruhIntegrandDeriv
  calc ‖_ + _‖ ≤ ‖_‖ + ‖_‖ := norm_add_le _ _
    _ ≤ _ := (add_le_add hT1 hT2).trans_eq (by ring)

private lemma unruhTwoPointStrip_regular {n : ℕ} (u : MassShell.Space (n + 1)) (hu : ‖u‖ = 1)
    (ħ : ℝ) {m : ℝ} (hm : 0 < m)
    {f g : 𝓢(Spacetime (n + 1), ℝ)} (hf_cs : HasCompactSupport f) (hg_cs : HasCompactSupport g)
    (hf_w : tsupport (f : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u)
    (hg_w : tsupport (g : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u) :
    DifferentiableOn ℂ (unruhTwoPointStrip u ħ m f g)
        {z : ℂ | -2 * Real.pi < z.im ∧ z.im < 0} ∧
      ContinuousOn (unruhTwoPointStrip u ħ m f g)
        {z : ℂ | -2 * Real.pi ≤ z.im ∧ z.im ≤ 0} := by
  let S_open : Set ℂ := {z : ℂ | -2 * Real.pi < z.im ∧ z.im < 0}
  let S_closed : Set ℂ := {z : ℂ | -2 * Real.pi ≤ z.im ∧ z.im ≤ 0}
  let I : ℂ → ℂ := fun z =>
    ∫ q : EuclideanSpace ℝ (Fin n) × ℝ, unruhIntegrand u m f g z q ∂(volume.prod volume)
  obtain ⟨Cf, Cg, Cdf, Cdg, hCf, hCg, hCdf, hCdg, hB⟩ :=
    unruhIntegrand_strip_bounds u hu hm hf_cs hg_cs hf_w hg_w
  have hdom_k : Integrable (fun k : EuclideanSpace ℝ (Fin n) =>
      (1 + ‖k‖) ^ (-((n + 2 : ℕ) : ℝ))) volume := by
    apply integrable_one_add_norm
    rw [finrank_euclideanSpace_fin]
    exact_mod_cast (by omega : n < n + 2)
  have hdom_base : Integrable (fun q : EuclideanSpace ℝ (Fin n) × ℝ =>
      (1 + ‖q.1‖) ^ (-((n + 2 : ℕ) : ℝ)) * (1 + q.2 ^ 2)⁻¹) (volume.prod volume) :=
    hdom_k.mul_prod integrable_inv_one_add_sq
  have hΦ_meas : ∀ z : ℂ, AEStronglyMeasurable (unruhIntegrand u m f g z) (volume.prod volume) :=
    fun z => (unruhIntegrand_continuous_q u m f.continuous hf_cs g.continuous hg_cs z).aestronglyMeasurable
  have hΦ'_meas : ∀ z : ℂ,
      AEStronglyMeasurable (unruhIntegrandDeriv u m f g z) (volume.prod volume) := fun z =>
    (unruhIntegrandDeriv_continuous_q u m f.continuous hf_cs g.continuous hg_cs z).aestronglyMeasurable
  have hΦ_ball_bound : ∀ z₀ : ℂ, ∀ z ∈ Metric.ball z₀ 1, z ∈ S_closed →
      ∀ q : EuclideanSpace ℝ (Fin n) × ℝ,
        ‖unruhIntegrand u m f g z q‖ ≤ (Cf * Cg * (2 * (1 + (‖z₀‖ + 1) ^ 2))) *
          ((1 + ‖q.1‖) ^ (-((n + 2 : ℕ) : ℝ)) * (1 + q.2 ^ 2)⁻¹) :=
    fun z₀ z hzb hzs q => unruhIntegrand_ball_bound u m hCf hCg
      (fun hz k s => ⟨(hB hz k s).1, (hB hz k s).2.1⟩) hzb hzs q
  have hΦ'_ball_bound : ∀ z₀ : ℂ, ∀ z ∈ Metric.ball z₀ 1, z ∈ S_closed →
      ∀ q : EuclideanSpace ℝ (Fin n) × ℝ,
        ‖unruhIntegrandDeriv u m f g z q‖ ≤ ((Cdf * Cg + Cf * Cdg) * (1 + (‖z₀‖ + 1) ^ 2)) *
          ((1 + ‖q.1‖) ^ (-((n + 2 : ℕ) : ℝ)) * (1 + q.2 ^ 2)⁻¹) :=
    fun z₀ z hzb hzs q => unruhIntegrandDeriv_ball_bound u m hCf hCg hCdf hCdg hB hzb hzs q
  have hI_diff : DifferentiableOn ℂ I S_open := by
    intro z₀ hz₀
    let δ : ℝ := min 1 (min (z₀.im + 2 * Real.pi) (-z₀.im)) / 2
    have hδ_pos : 0 < δ := by
      have h1 : 0 < z₀.im + 2 * Real.pi := by linarith [hz₀.1]
      have h2 : 0 < -z₀.im := by linarith [hz₀.2]
      dsimp [δ]
      positivity
    have hball_sub1 : Metric.ball z₀ δ ⊆ Metric.ball z₀ 1 := by
      intro z hz
      have hδ1 : δ ≤ 1 := by dsimp [δ]; linarith [min_le_left 1 (min (z₀.im + 2 * Real.pi) (-z₀.im))]
      exact Metric.ball_subset_ball hδ1 hz
    have hball_open : Metric.ball z₀ δ ⊆ S_open := by
      intro z hz
      have hdist : ‖z - z₀‖ < δ := by simpa [Metric.mem_ball, dist_eq_norm] using hz
      have him : |z.im - z₀.im| < δ :=
        (Complex.abs_im_le_norm (z - z₀)).trans_lt (by simpa using hdist)
      have hδ_a : δ ≤ (z₀.im + 2 * Real.pi) / 2 := by
        dsimp [δ]
        have := min_le_right 1 (min (z₀.im + 2 * Real.pi) (-z₀.im))
        have := min_le_left (z₀.im + 2 * Real.pi) (-z₀.im)
        linarith
      have hδ_b : δ ≤ (-z₀.im) / 2 := by
        dsimp [δ]
        have := min_le_right 1 (min (z₀.im + 2 * Real.pi) (-z₀.im))
        have := min_le_right (z₀.im + 2 * Real.pi) (-z₀.im)
        linarith
      have him_l : -2 * Real.pi < z.im := by linarith [(abs_lt.mp him).1, hz₀.1]
      have him_r : z.im < 0 := by linarith [(abs_lt.mp him).2, hz₀.2]
      exact ⟨him_l, him_r⟩
    have hderiv_at := hasDerivAt_integral_of_dominated_loc_of_deriv_le
      (F := unruhIntegrand u m f g) (F' := unruhIntegrandDeriv u m f g)
      (Metric.isOpen_ball.mem_nhds (Metric.mem_ball_self hδ_pos))
      (Eventually.of_forall hΦ_meas)
      (unruhIntegrand_prod_integrable u hu hm hf_cs hg_cs hf_w hg_w ⟨hz₀.1.le, hz₀.2.le⟩)
      (hΦ'_meas z₀)
      (ae_of_all _ fun q z hz =>
        hΦ'_ball_bound z₀ z (hball_sub1 hz) ⟨(hball_open hz).1.le, (hball_open hz).2.le⟩ q)
      (hdom_base.const_mul ((Cdf * Cg + Cf * Cdg) * (1 + (‖z₀‖ + 1) ^ 2)))
      (ae_of_all _ fun q z _ =>
        unruhIntegrand_hasDerivAt u m f.continuous hf_cs g.continuous hg_cs z q)
    exact hderiv_at.2.differentiableAt.differentiableWithinAt
  have hI_cont : ContinuousOn I S_closed := by
    rw [Metric.continuousOn_iff]
    intro z₀ hz₀ ε hε
    have hcont_ball : ContinuousOn I (S_closed ∩ Metric.ball z₀ 1) := by
      dsimp only [I]
      refine continuousOn_of_dominated
        (F := unruhIntegrand u m f g)
        (bound := fun q => (Cf * Cg * (2 * (1 + (‖z₀‖ + 1) ^ 2))) *
          ((1 + ‖q.1‖) ^ (-((n + 2 : ℕ) : ℝ)) * (1 + q.2 ^ 2)⁻¹))
        (fun z _ => hΦ_meas z)
        (fun z hz => ae_of_all _ fun q => hΦ_ball_bound z₀ z hz.2 hz.1 q)
        (hdom_base.const_mul (Cf * Cg * (2 * (1 + (‖z₀‖ + 1) ^ 2))))
        (ae_of_all _ fun q =>
          (unruhIntegrand_continuous_z u m f.continuous hf_cs g.continuous hg_cs q).continuousOn)
    have hca := Metric.continuousOn_iff.mp hcont_ball z₀ ⟨hz₀, Metric.mem_ball_self zero_lt_one⟩ ε hε
    obtain ⟨δ, hδ, hmap⟩ := hca
    refine ⟨min δ 1, lt_min hδ zero_lt_one, fun z hzs hzd => ?_⟩
    exact hmap z ⟨hzs, Metric.mem_ball.mpr (hzd.trans_le (min_le_right _ _))⟩
      (hzd.trans_le (min_le_left _ _))
  have hcongr_open : Set.EqOn (unruhTwoPointStrip u ħ m f g)
      (fun z => ((unruhNormFactor n ħ : ℝ) : ℂ) * I z) S_open := fun z hz =>
    unruhTwoPointStrip_eq_prod_integral u hu ħ hm hf_cs hg_cs hf_w hg_w ⟨hz.1.le, hz.2.le⟩
  have hcongr_closed : Set.EqOn (unruhTwoPointStrip u ħ m f g)
      (fun z => ((unruhNormFactor n ħ : ℝ) : ℂ) * I z) S_closed := fun z hz =>
    unruhTwoPointStrip_eq_prod_integral u hu ħ hm hf_cs hg_cs hf_w hg_w hz
  exact ⟨(hI_diff.const_mul _).congr hcongr_open,
    (hI_cont.const_mul _).congr hcongr_closed⟩

theorem unitaryShellFeature_directionalBoost {n : ℕ} {ħ m : ℝ} (hħ : 0 ≤ ħ) (hm : 0 < m)
    (u : MassShell.Space (n + 1)) (hu : ‖u‖ = 1) (t : ℝ) (f : 𝓢(Spacetime (n + 1), ℝ)) :
    DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
        (DotProduct.FeatureDensity.ofRealSchwartz
          (lorentzSchwartzReal (DotProduct.directionalBoostLorentz u hu t) f)) =
      DotProduct.directionalBoostUnitary n m hm u t
        (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
          (DotProduct.FeatureDensity.ofRealSchwartz f)) := by
  let Λ := DotProduct.directionalBoostLorentz u hu t
  have h1 : DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
      (DotProduct.FeatureDensity.ofRealSchwartz (lorentzSchwartzReal Λ f)) =
      DotProduct.shellFeature (n + 1) ħ m hħ hm
        ((DotProduct.Extension.transverseScale (n + 1) : ℂ) •
          DotProduct.lorentzSchwartz Λ (DotProduct.FeatureDensity.ofRealSchwartz f)) := by
    rw [ofRealSchwartz_lorentzSchwartzReal]
    rfl
  rw [h1, ← (DotProduct.lorentzSchwartz Λ).map_smul, DotProduct.shellFeature_lorentz n ħ m hħ hm Λ,
    DotProduct.lorentzUnitary_directionalBoost n m hm u hu t]
  rfl

private lemma shellPlaneIntegral_alignSplit_sinh {n : ℕ} {u : MassShell.Space (n + 1)} (hu : ‖u‖ = 1)
    {m : ℝ} (hm : 0 < m) (f : Spacetime (n + 1) → ℝ) (s : ℝ) (kPerp : EuclideanSpace ℝ (Fin n)) :
    (∫ p : Spacetime (n + 1),
      Complex.exp (Complex.I *
        ((p.1 * DotProduct.modeDispersion m
            (alignSplitEquiv u (mPerp m kPerp * Real.sinh s, kPerp)) -
          inner ℝ p.2 (alignSplitEquiv u (mPerp m kPerp * Real.sinh s, kPerp)) : ℝ) : ℂ)) *
        (f p : ℂ)) =
      wedgeWavepacket u m f (s : ℂ) kPerp := by
  unfold wedgeWavepacket
  refine integral_congr_ae (ae_of_all _ fun p => ?_)
  dsimp only
  rw [modeDispersion_alignSplitEquiv_sinh u hm s kPerp,
    inner_alignSplitEquiv hu p.2 (mPerp m kPerp * Real.sinh s) kPerp,
    ← Complex.ofReal_cosh, ← Complex.ofReal_sinh, real_inner_comm kPerp (projPerp u p.2), mul_comm]
  congr 2
  unfold xPar
  push_cast
  ring

/-- Bridge from Paper 1's Fock boost inner product `⟨V_f, U_boost(-η) V_g⟩` to the rapidity
wavepacket integral on the lower boundary `Im z = 0`. -/
theorem inner_unitaryShellFeature_boost_eq {n : ℕ} {ħ m : ℝ} (hħ : 0 ≤ ħ) (hm : 0 < m)
    (u : MassShell.Space (n + 1)) (hu : ‖u‖ = 1) (η : ℝ)
    (f g : 𝓢(Spacetime (n + 1), ℝ)) :
    inner ℂ
        (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
          (DotProduct.FeatureDensity.ofRealSchwartz f))
        (DotProduct.directionalBoostUnitary n m hm u (-η)
          (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
            (DotProduct.FeatureDensity.ofRealSchwartz g))) =
      ((unruhNormFactor n ħ : ℝ) : ℂ) *
        ∫ kPerp : EuclideanSpace ℝ (Fin n), ∫ s : ℝ,
          star (wedgeWavepacket u m f (s : ℂ) kPerp) *
            wedgeWavepacket u m g ((s + η : ℝ) : ℂ) kPerp := by
  let g_η := lorentzSchwartzReal (DotProduct.directionalBoostLorentz u hu (-η)) g
  have hboost : DotProduct.directionalBoostUnitary n m hm u (-η)
      (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
        (DotProduct.FeatureDensity.ofRealSchwartz g)) =
      DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
        (DotProduct.FeatureDensity.ofRealSchwartz g_η) :=
    (unitaryShellFeature_directionalBoost hħ hm u hu (-η) g).symm
  rw [hboost]
  rcases eq_or_lt_of_le hħ with rfl | hħ_pos
  · have hVf : DotProduct.Extension.unitaryShellFeature (n + 1) 0 m le_rfl hm
        (DotProduct.FeatureDensity.ofRealSchwartz f) = 0 := by
      apply Lp.ext
      filter_upwards [DotProduct.Extension.unitaryShellFeature_ae (n + 1) 0 m le_rfl hm
        (DotProduct.FeatureDensity.ofRealSchwartz f)] with k hk
      simpa using hk
    rw [hVf, inner_zero_left]
    simp [unruhNormFactor]
  · let Vf := DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
      (DotProduct.FeatureDensity.ofRealSchwartz f)
    let Vg := DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
      (DotProduct.FeatureDensity.ofRealSchwartz g_η)
    let A (h : 𝓢(Spacetime (n + 1), ℝ)) (k : MassShell.Space (n + 1)) : ℂ :=
      ∫ p : Spacetime (n + 1),
        Complex.exp (Complex.I * ((p.1 * DotProduct.modeDispersion m k - inner ℝ p.2 k : ℝ) : ℂ)) *
          (h p : ℂ)
    let c : ℝ := ħ * (DotProduct.Extension.transverseScale (n + 1)) ^ 2 / 2
    have hc_pos : 0 < c := unruhNormFactor_nonneg hħ |>.lt_of_ne' (by
      unfold unruhNormFactor DotProduct.Extension.transverseScale
      positivity)
    have hL2_inner : Integrable (fun k : MassShell.Space (n + 1) =>
        inner ℂ (Vf k) (Vg k)) volume :=
      L2.integrable_inner Vf Vg
    have hL2_int : Integrable (fun k : MassShell.Space (n + 1) =>
        star (Vf k) * Vg k) volume := by
      refine hL2_inner.congr (ae_of_all _ fun k => ?_)
      dsimp only
      rw [RCLike.inner_apply, starRingEnd_apply]
      ring
    have hinner_eq : inner ℂ Vf Vg =
        (c : ℂ) * ∫ k : MassShell.Space (n + 1),
          ((DotProduct.modeDispersion m k)⁻¹ : ℂ) * star (A f k) * A g_η k := by
      rw [L2.inner_def, ← integral_const_mul]
      refine integral_congr_ae ?_
      filter_upwards [DotProduct.Extension.unitaryShellFeature_ae (n + 1) ħ m hħ hm
          (DotProduct.FeatureDensity.ofRealSchwartz f),
        DotProduct.Extension.unitaryShellFeature_ae (n + 1) ħ m hħ hm
          (DotProduct.FeatureDensity.ofRealSchwartz g_η)] with k hfk hgk
      change inner ℂ (Vf k) (Vg k) = _
      rw [RCLike.inner_apply, starRingEnd_apply, hfk, hgk]
      have hω : 0 < DotProduct.modeDispersion m k := DotProduct.modeDispersion_pos hm k
      have hsqrt_sq : (Real.sqrt (ħ / (2 * DotProduct.modeDispersion m k)) : ℂ) ^ 2 =
          ((ħ / (2 * DotProduct.modeDispersion m k) : ℝ) : ℂ) := by
        rw [← Complex.ofReal_pow, Real.sq_sqrt (div_nonneg hħ (by positivity))]
      have hstar_ofReal : ∀ r : ℝ, star (r : ℂ) = (r : ℂ) := fun r => by
        rw [Complex.star_def, Complex.conj_ofReal]
      simp only [DotProduct.FeatureDensity.ofRealSchwartz, SchwartzMap.postcompCLM_apply,
        Complex.ofRealCLM_apply, star_mul, hstar_ofReal]
      have hAf : (∫ p : Spacetime (n + 1),
          Complex.exp (Complex.I * ((p.1 * DotProduct.modeDispersion m k - inner ℝ p.2 k : ℝ) : ℂ)) *
            (f p : ℂ)) = A f k := rfl
      have hAg : (∫ p : Spacetime (n + 1),
          Complex.exp (Complex.I * ((p.1 * DotProduct.modeDispersion m k - inner ℝ p.2 k : ℝ) : ℂ)) *
            (g_η p : ℂ)) = A g_η k := rfl
      rw [hAf, hAg]
      change _ = (c : ℂ) * (((DotProduct.modeDispersion m k : ℂ)⁻¹ *
        star (A f k)) * A g_η k)
      have hc_def : (c : ℂ) = (ħ : ℂ) * (DotProduct.Extension.transverseScale (n + 1) : ℂ) ^ 2 / 2 := by
        dsimp [c]; push_cast; rfl
      have hω_ne : (DotProduct.modeDispersion m k : ℂ) ≠ 0 :=
        Complex.ofReal_ne_zero.mpr hω.ne'
      have hprod : ((Real.sqrt (ħ / (2 * DotProduct.modeDispersion m k)) : ℂ) *
          ((DotProduct.Extension.transverseScale (n + 1) : ℂ) * A g_η k)) *
        (star (A f k) * (DotProduct.Extension.transverseScale (n + 1) : ℂ) *
          (Real.sqrt (ħ / (2 * DotProduct.modeDispersion m k)) : ℂ)) =
        (Real.sqrt (ħ / (2 * DotProduct.modeDispersion m k)) : ℂ) ^ 2 *
          (DotProduct.Extension.transverseScale (n + 1) : ℂ) ^ 2 * star (A f k) * A g_η k := by
        ring
      rw [hprod, hsqrt_sq, hc_def]
      push_cast
      field_simp [hω_ne]
    let K : MassShell.Space (n + 1) → ℂ := fun k =>
      ((DotProduct.modeDispersion m k)⁻¹ : ℂ) * star (A f k) * A g_η k
    have hK_eq : K =ᵐ[volume] fun k => ((c⁻¹ : ℝ) : ℂ) * (star (Vf k) * Vg k) := by
      filter_upwards [DotProduct.Extension.unitaryShellFeature_ae (n + 1) ħ m hħ hm
          (DotProduct.FeatureDensity.ofRealSchwartz f),
        DotProduct.Extension.unitaryShellFeature_ae (n + 1) ħ m hħ hm
          (DotProduct.FeatureDensity.ofRealSchwartz g_η)] with k hfk hgk
      rw [hfk, hgk]
      have hω : 0 < DotProduct.modeDispersion m k := DotProduct.modeDispersion_pos hm k
      have hsqrt_sq : (Real.sqrt (ħ / (2 * DotProduct.modeDispersion m k)) : ℂ) ^ 2 =
          ((ħ / (2 * DotProduct.modeDispersion m k) : ℝ) : ℂ) := by
        rw [← Complex.ofReal_pow, Real.sq_sqrt (div_nonneg hħ (by positivity))]
      have hts_ne : (DotProduct.Extension.transverseScale (n + 1) : ℂ) ≠ 0 := by
        unfold DotProduct.Extension.transverseScale
        exact Complex.ofReal_ne_zero.mpr (Real.rpow_pos_of_pos (by positivity) _).ne'
      have hc_ne : (c : ℂ) ≠ 0 := Complex.ofReal_ne_zero.mpr hc_pos.ne'
      have hħ_ne : (ħ : ℂ) ≠ 0 := Complex.ofReal_ne_zero.mpr hħ_pos.ne'
      dsimp [K]
      simp only [DotProduct.FeatureDensity.ofRealSchwartz, SchwartzMap.postcompCLM_apply,
        Complex.ofRealCLM_apply, map_mul, Complex.conj_ofReal]
      have hAf : (∫ p : Spacetime (n + 1),
          Complex.exp (Complex.I * ((p.1 * DotProduct.modeDispersion m k - inner ℝ p.2 k : ℝ) : ℂ)) *
            (f p : ℂ)) = A f k := rfl
      have hAg : (∫ p : Spacetime (n + 1),
          Complex.exp (Complex.I * ((p.1 * DotProduct.modeDispersion m k - inner ℝ p.2 k : ℝ) : ℂ)) *
            (g_η p : ℂ)) = A g_η k := rfl
      rw [hAf, hAg]
      have hc_def : (c : ℂ) = (ħ : ℂ) * (DotProduct.Extension.transverseScale (n + 1) : ℂ) ^ 2 / 2 := by
        dsimp [c]; push_cast; rfl
      have hω_ne : (DotProduct.modeDispersion m k : ℂ) ≠ 0 :=
        Complex.ofReal_ne_zero.mpr hω.ne'
      have hprod : ((Real.sqrt (ħ / (2 * DotProduct.modeDispersion m k)) : ℂ) *
          ((DotProduct.Extension.transverseScale (n + 1) : ℂ) * (starRingEnd ℂ) (A f k))) *
        ((Real.sqrt (ħ / (2 * DotProduct.modeDispersion m k)) : ℂ) *
          ((DotProduct.Extension.transverseScale (n + 1) : ℂ) * A g_η k)) =
        (Real.sqrt (ħ / (2 * DotProduct.modeDispersion m k)) : ℂ) ^ 2 *
          (DotProduct.Extension.transverseScale (n + 1) : ℂ) ^ 2 *
          (starRingEnd ℂ) (A f k) * A g_η k := by ring
      rw [Complex.ofReal_inv, hprod, hsqrt_sq, hc_def]
      push_cast
      field_simp [hts_ne, hħ_ne, hω_ne]
    have hK_int : Integrable K volume := (hL2_int.const_mul _).congr hK_eq.symm
    have hK_split_int : Integrable (K ∘ alignSplitEquiv u) (volume.prod volume) :=
      ((measurePreserving_alignSplitEquiv u).integrable_comp_emb
        (alignSplitEquiv u).measurableEmbedding).mpr hK_int
    have hK_split : (∫ k : MassShell.Space (n + 1), K k) =
        ∫ z : ℝ × EuclideanSpace ℝ (Fin n), (K ∘ alignSplitEquiv u) z :=
      ((measurePreserving_alignSplitEquiv u).integral_comp' K).symm
    let T : ℝ × EuclideanSpace ℝ (Fin n) → ℝ × EuclideanSpace ℝ (Fin n) :=
      fun z => (mPerp m z.2 * Real.sinh z.1, z.2)
    have hT_map : ((volume : Measure ℝ).prod (volume : Measure (EuclideanSpace ℝ (Fin n)))).map T =
        ((volume : Measure ℝ).prod (volume : Measure (EuclideanSpace ℝ (Fin n)))).withDensity
          (fun z => ENNReal.ofReal ((Real.sqrt (z.1 ^ 2 + (mPerp m z.2) ^ 2))⁻¹)) :=
      DotProduct.MassShell.volume_rapidity volume (mPerp m) (mPerp_measurable m)
        (ae_of_all _ (mPerp_pos hm))
    let Φ_prod : ℝ × EuclideanSpace ℝ (Fin n) → ℂ :=
      fun z => star (A f (alignSplitEquiv u z)) * A g_η (alignSplitEquiv u z)
    have hA_cont : ∀ h : 𝓢(Spacetime (n + 1), ℝ), Continuous (A h) := fun h => by
      have h1 : Integrable (fun p : Spacetime (n + 1) => ‖(h p : ℂ)‖) volume := by
        let hs := SchwartzMap.compCLMOfContinuousLinearEquiv ℝ
          (DotProduct.WightmanField.spacetimeToL2 (n + 1)) h
        have hgs : Integrable (fun v => ‖(hs v : ℂ)‖) volume := by
          simpa [Complex.norm_real] using hs.integrable.norm
        have hpres := WithLp.volume_preserving_ofLp ℝ (EuclideanSpace ℝ (Fin (n + 1)))
        exact (hpres.integrable_comp_emb
          (MeasurableEquiv.toLp 2 (ℝ × EuclideanSpace ℝ (Fin (n + 1)))).symm.measurableEmbedding).mp hgs
      refine continuous_of_dominated (bound := fun p => ‖(h p : ℂ)‖) (fun k => ?_) (fun k => ?_)
        h1 (ae_of_all _ fun p => ?_)
      · have hc : Continuous (fun p : Spacetime (n + 1) =>
            Complex.exp (Complex.I * ((p.1 * DotProduct.modeDispersion m k - inner ℝ p.2 k : ℝ) : ℂ)) *
              (h p : ℂ)) :=
          (Complex.continuous_exp.comp (continuous_const.mul
            (Complex.continuous_ofReal.comp ((continuous_fst.mul continuous_const).sub
              (continuous_snd.inner continuous_const))))).mul
            (Complex.continuous_ofReal.comp h.continuous)
        exact hc.aestronglyMeasurable
      · refine ae_of_all _ fun p => ?_
        rw [norm_mul, Complex.norm_exp]
        simp [Complex.mul_re]
      · have hd : Continuous (DotProduct.modeDispersion (d := n + 1) m) := by
          unfold DotProduct.modeDispersion; fun_prop
        refine (Complex.continuous_exp.comp (continuous_const.mul
          (Complex.continuous_ofReal.comp ((continuous_const.mul hd).sub
            (continuous_const.inner continuous_id))))).mul continuous_const
    have hΦ_cont : Continuous Φ_prod := by
      have hae : Continuous (alignSplitEquiv u) :=
        (DotProduct.MassShell.align u).continuous.comp
          ((DotProduct.MassShell.splitIsometry n).symm.continuous.comp
            (WithLp.prodContinuousLinearEquiv 2 ℝ ℝ (MassShell.Space n)).symm.continuous)
      exact (Complex.continuous_conj.comp ((hA_cont f).comp hae)).mul ((hA_cont g_η).comp hae)
    let w_nn : ℝ × EuclideanSpace ℝ (Fin n) → NNReal := fun z =>
      ((Real.sqrt (z.1 ^ 2 + (mPerp m z.2) ^ 2))⁻¹).toNNReal
    have hw_cont : Continuous (fun z : ℝ × EuclideanSpace ℝ (Fin n) =>
        (Real.sqrt (z.1 ^ 2 + (mPerp m z.2) ^ 2))⁻¹) := by
      refine Continuous.inv₀ (Real.continuous_sqrt.comp ((continuous_fst.pow 2).add
        ((mPerp_continuous m).comp continuous_snd |>.pow 2))) fun z => ?_
      have hmp : 0 < mPerp m z.2 := mPerp_pos hm z.2
      exact (Real.sqrt_pos.mpr (by positivity)).ne'
    have hw_nn_meas : Measurable w_nn :=
      (continuous_real_toNNReal.comp hw_cont).measurable
    have hw_meas : Measurable (fun z : ℝ × EuclideanSpace ℝ (Fin n) =>
        ENNReal.ofReal ((Real.sqrt (z.1 ^ 2 + (mPerp m z.2) ^ 2))⁻¹)) :=
      ENNReal.measurable_ofReal.comp hw_cont.measurable
    have hT_meas : Measurable T :=
      ((mPerp_measurable m).comp measurable_snd |>.mul
        (Real.continuous_sinh.measurable.comp measurable_fst)).prodMk measurable_snd
    have hK_split_eq : (K ∘ alignSplitEquiv u) = fun z =>
        ((Real.sqrt (z.1 ^ 2 + (mPerp m z.2) ^ 2))⁻¹ : ℂ) * Φ_prod z := by
      funext ⟨k₁, kPerp⟩
      dsimp [K, Φ_prod]
      rw [modeDispersion_alignSplitEquiv u m k₁ kPerp]
      ring
    have hrap_int : (∫ z : ℝ × EuclideanSpace ℝ (Fin n), (K ∘ alignSplitEquiv u) z) =
        ∫ z : ℝ × EuclideanSpace ℝ (Fin n), Φ_prod (T z) := by
      rw [hK_split_eq]
      have hwd : (∫ z : ℝ × EuclideanSpace ℝ (Fin n),
            ((Real.sqrt (z.1 ^ 2 + (mPerp m z.2) ^ 2))⁻¹ : ℂ) * Φ_prod z) =
          ∫ z : ℝ × EuclideanSpace ℝ (Fin n), Φ_prod z
            ∂(((volume : Measure ℝ).prod volume).withDensity
              (fun z => ENNReal.ofReal ((Real.sqrt (z.1 ^ 2 + (mPerp m z.2) ^ 2))⁻¹))) := by
        rw [integral_withDensity_eq_integral_toReal_smul hw_meas
          (ae_of_all _ fun _ => ENNReal.ofReal_lt_top)]
        refine integral_congr_ae (ae_of_all _ fun z => ?_)
        dsimp only
        rw [ENNReal.toReal_ofReal (by positivity), Complex.real_smul, Complex.ofReal_inv]
      change _ = ∫ z : ℝ × EuclideanSpace ℝ (Fin n), Φ_prod (T z) ∂(volume.prod volume)
      rw [hwd, ← hT_map, integral_map hT_meas.aemeasurable hΦ_cont.aestronglyMeasurable]
    have hΦ_T_int : Integrable (fun z : ℝ × EuclideanSpace ℝ (Fin n) => Φ_prod (T z))
        (volume.prod volume) := by
      have hK_wd : Integrable Φ_prod
          (((volume : Measure ℝ).prod volume).withDensity (fun z => (w_nn z : ENNReal))) := by
        rw [integrable_withDensity_iff_integrable_smul hw_nn_meas]
        refine hK_split_int.congr (ae_of_all _ fun z => ?_)
        dsimp only
        rw [hK_split_eq, NNReal.smul_def, Complex.real_smul,
          Real.coe_toNNReal _ (by positivity), Complex.ofReal_inv]
      have hT_map_nn : ((volume : Measure ℝ).prod (volume : Measure (EuclideanSpace ℝ (Fin n)))).map T =
          ((volume : Measure ℝ).prod (volume : Measure (EuclideanSpace ℝ (Fin n)))).withDensity
            (fun z => (w_nn z : ENNReal)) := hT_map
      rw [← hT_map_nn] at hK_wd
      exact (integrable_map_measure hΦ_cont.aestronglyMeasurable hT_meas.aemeasurable).mp hK_wd
    have hΦ_T_eq : (fun z : ℝ × EuclideanSpace ℝ (Fin n) => Φ_prod (T z)) =
        fun z => star (wedgeWavepacket u m f (z.1 : ℂ) z.2) *
          wedgeWavepacket u m g ((z.1 + η : ℝ) : ℂ) z.2 := by
      funext ⟨s, kPerp⟩
      dsimp only [Φ_prod, T, A]
      rw [shellPlaneIntegral_alignSplit_sinh hu hm f s kPerp,
        shellPlaneIntegral_alignSplit_sinh hu hm g_η s kPerp]
      congr 1
      have hgη_eq : (g_η : Spacetime (n + 1) → ℝ) =
          fun p => g ((DotProduct.directionalBoostLorentz u hu (-η)).symm p) := rfl
      have hboost_g := wedgeWavepacket_lorentzBoost u hu m g (-η) (s : ℂ) kPerp
      rw [hgη_eq, hboost_g]
      congr 1
      push_cast
      ring
    rw [hinner_eq, hK_split, hrap_int, hΦ_T_eq]
    have hfub := integral_prod_symm
      (fun z : ℝ × EuclideanSpace ℝ (Fin n) =>
        star (wedgeWavepacket u m f (z.1 : ℂ) z.2) *
          wedgeWavepacket u m g ((z.1 + η : ℝ) : ℂ) z.2)
      (hΦ_T_eq ▸ hΦ_T_int)
    change (c : ℂ) * (∫ z : ℝ × EuclideanSpace ℝ (Fin n),
        star (wedgeWavepacket u m f (z.1 : ℂ) z.2) *
          wedgeWavepacket u m g ((z.1 + η : ℝ) : ℂ) z.2) = _
    rw [show (volume : Measure (ℝ × EuclideanSpace ℝ (Fin n))) = volume.prod volume from rfl, hfub]
    rfl

/-- **Exact `2π`-KMS Theorem for the Vacuum Boost Two-Point Function:**
For real Schwartz tests `f, g` compactly supported in `RightRindlerWedge u`:
1. `unruhTwoPointStrip u ħ m f g` is holomorphic (`DifferentiableOn ℂ`) on `{-2π < Im z < 0}`
   and continuous on the closed strip `{-2π ≤ Im z ≤ 0}`.
2. On the lower boundary `z = η ∈ ℝ`, it equals the rapidity two-point integral AND Paper 1's
   Fock boost expectation `⟨V_f, U_boost(-η) V_g⟩ = ⟨Ω, Φ(f) Φ(boost(-η) g) Ω⟩`.
3. On the upper KMS boundary `z = η - 2π i`, it equals the swapped expectation
   `⟨U_boost(-η) V_g, V_f⟩ = ⟨Ω, Φ(boost(-η) g) Φ(f) Ω⟩ = star (unruhTwoPointStrip ... η)`. -/
theorem unruh_kms_two_point {n : ℕ} (u : MassShell.Space (n + 1)) (hu : ‖u‖ = 1)
    {ħ m : ℝ} (hħ : 0 ≤ ħ) (hm : 0 < m)
    {f g : 𝓢(Spacetime (n + 1), ℝ)} (hf_cs : HasCompactSupport f) (hg_cs : HasCompactSupport g)
    (hf_w : tsupport (f : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u)
    (hg_w : tsupport (g : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u) :
    DifferentiableOn ℂ (unruhTwoPointStrip u ħ m f g)
        {z : ℂ | -2 * Real.pi < z.im ∧ z.im < 0} ∧
      ContinuousOn (unruhTwoPointStrip u ħ m f g)
        {z : ℂ | -2 * Real.pi ≤ z.im ∧ z.im ≤ 0} ∧
      (∀ η : ℝ,
        unruhTwoPointStrip u ħ m f g (η : ℂ) =
          inner ℂ
            (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
              (DotProduct.FeatureDensity.ofRealSchwartz f))
            (DotProduct.directionalBoostUnitary n m hm u (-η)
              (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
                (DotProduct.FeatureDensity.ofRealSchwartz g)))) ∧
      (∀ η : ℝ,
        unruhTwoPointStrip u ħ m f g ((η : ℂ) - 2 * Real.pi * Complex.I) =
          inner ℂ
            (DotProduct.directionalBoostUnitary n m hm u (-η)
              (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
                (DotProduct.FeatureDensity.ofRealSchwartz g)))
            (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
              (DotProduct.FeatureDensity.ofRealSchwartz f)) ∧
          unruhTwoPointStrip u ħ m f g ((η : ℂ) - 2 * Real.pi * Complex.I) =
            star (unruhTwoPointStrip u ħ m f g (η : ℂ))) := by
  obtain ⟨hdiff, hcont⟩ := unruhTwoPointStrip_regular u hu ħ hm hf_cs hg_cs hf_w hg_w
  have hlower : ∀ η : ℝ,
      unruhTwoPointStrip u ħ m f g (η : ℂ) =
        inner ℂ
          (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
            (DotProduct.FeatureDensity.ofRealSchwartz f))
          (DotProduct.directionalBoostUnitary n m hm u (-η)
            (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
              (DotProduct.FeatureDensity.ofRealSchwartz g))) := by
    intro η
    rw [inner_unitaryShellFeature_boost_eq hħ hm u hu η f g]
    unfold unruhTwoPointStrip
    congr 1
    refine integral_congr_ae (ae_of_all _ fun kPerp => ?_)
    have hshift :
        (∫ s : ℝ, star (wedgeWavepacket u m f ((s : ℂ) - star ((η : ℂ) / 2)) kPerp) *
          wedgeWavepacket u m g ((s : ℂ) + (η : ℂ) / 2) kPerp) =
        ∫ s : ℝ, star (wedgeWavepacket u m f (s : ℂ) kPerp) *
          wedgeWavepacket u m g ((s + η : ℝ) : ℂ) kPerp := by
      have h1 := integral_add_right_eq_self (μ := volume)
        (fun s : ℝ => star (wedgeWavepacket u m f ((s : ℂ) - star ((η : ℂ) / 2)) kPerp) *
          wedgeWavepacket u m g ((s : ℂ) + (η : ℂ) / 2) kPerp) (η / 2)
      rw [← h1]
      refine integral_congr_ae (ae_of_all _ fun s => ?_)
      dsimp only
      have heq1 : ((s + η / 2 : ℝ) : ℂ) - star ((η : ℂ) / 2) = (s : ℂ) := by
        simp [Complex.conj_ofReal]
      have heq2 : ((s + η / 2 : ℝ) : ℂ) + (η : ℂ) / 2 = ((s + η : ℝ) : ℂ) := by
        push_cast; ring
      rw [heq1, heq2]
    exact hshift
  have hupper : ∀ η : ℝ,
      unruhTwoPointStrip u ħ m f g ((η : ℂ) - 2 * Real.pi * Complex.I) =
        star (unruhTwoPointStrip u ħ m f g (η : ℂ)) := by
    intro η
    unfold unruhTwoPointStrip
    change _ = (starRingEnd ℂ) (((unruhNormFactor n ħ : ℝ) : ℂ) * _)
    rw [map_mul, Complex.conj_ofReal]
    congr 1
    rw [← integral_conj]
    have hswap_k :
        (∫ kPerp : EuclideanSpace ℝ (Fin n), ∫ s : ℝ,
          star (wedgeWavepacket u m f ((s : ℂ) - star (((η : ℂ) - 2 * Real.pi * Complex.I) / 2)) kPerp) *
            wedgeWavepacket u m g ((s : ℂ) + ((η : ℂ) - 2 * Real.pi * Complex.I) / 2) kPerp) =
        ∫ kPerp : EuclideanSpace ℝ (Fin n), ∫ s : ℝ,
          star (star (wedgeWavepacket u m f ((s : ℂ) - star ((η : ℂ) / 2)) (-kPerp)) *
            wedgeWavepacket u m g ((s : ℂ) + (η : ℂ) / 2) (-kPerp)) := by
      refine integral_congr_ae (ae_of_all _ fun kPerp => ?_)
      dsimp only
      have hshift :
          (∫ s : ℝ,
            star (wedgeWavepacket u m f ((s : ℂ) - star (((η : ℂ) - 2 * Real.pi * Complex.I) / 2)) kPerp) *
              wedgeWavepacket u m g ((s : ℂ) + ((η : ℂ) - 2 * Real.pi * Complex.I) / 2) kPerp) =
          ∫ s : ℝ,
            star (wedgeWavepacket u m f (((s - η / 2 : ℝ) : ℂ) - Real.pi * Complex.I) kPerp) *
              wedgeWavepacket u m g (((s + η / 2 : ℝ) : ℂ) - Real.pi * Complex.I) kPerp := by
        refine integral_congr_ae (ae_of_all _ fun s => ?_)
        dsimp only
        have heq1 : (s : ℂ) - star (((η : ℂ) - 2 * Real.pi * Complex.I) / 2) =
            ((s - η / 2 : ℝ) : ℂ) - Real.pi * Complex.I := by
          rw [Complex.star_def, map_div₀, map_sub, Complex.conj_ofReal, map_mul, map_mul,
            Complex.conj_ofNat, Complex.conj_ofReal, Complex.conj_I]
          push_cast
          ring
        have heq2 : (s : ℂ) + ((η : ℂ) - 2 * Real.pi * Complex.I) / 2 =
            ((s + η / 2 : ℝ) : ℂ) - Real.pi * Complex.I := by
          push_cast
          ring
        rw [heq1, heq2]
      rw [hshift]
      have hht :
          (∫ s : ℝ,
            star (wedgeWavepacket u m f (((s - η / 2 : ℝ) : ℂ) - Real.pi * Complex.I) kPerp) *
              wedgeWavepacket u m g (((s + η / 2 : ℝ) : ℂ) - Real.pi * Complex.I) kPerp) =
          ∫ s : ℝ,
            wedgeWavepacket u m f ((s - η / 2 : ℝ) : ℂ) (-kPerp) *
              star (wedgeWavepacket u m g ((s + η / 2 : ℝ) : ℂ) (-kPerp)) := by
        refine integral_congr_ae (ae_of_all _ fun s => ?_)
        dsimp only
        rw [bisognano_wichmann_half_turn, bisognano_wichmann_half_turn, star_star]
      rw [hht]
      have hconj_integrand :
          (∫ s : ℝ,
            wedgeWavepacket u m f ((s - η / 2 : ℝ) : ℂ) (-kPerp) *
              star (wedgeWavepacket u m g ((s + η / 2 : ℝ) : ℂ) (-kPerp))) =
          ∫ s : ℝ,
            star (star (wedgeWavepacket u m f ((s : ℂ) - star ((η : ℂ) / 2)) (-kPerp)) *
              wedgeWavepacket u m g ((s : ℂ) + (η : ℂ) / 2) (-kPerp)) := by
        refine integral_congr_ae (ae_of_all _ fun s => ?_)
        dsimp only
        have heq1 : (s : ℂ) - star ((η : ℂ) / 2) = ((s - η / 2 : ℝ) : ℂ) := by
          simp [Complex.conj_ofReal]
        have heq2 : (s : ℂ) + (η : ℂ) / 2 = ((s + η / 2 : ℝ) : ℂ) := by
          push_cast; rfl
        rw [heq1, heq2, star_mul, star_star, mul_comm]
      exact hconj_integrand
    rw [hswap_k]
    have hneg_k := integral_neg_eq_self (fun kPerp : EuclideanSpace ℝ (Fin n) =>
      ∫ s : ℝ, star (star (wedgeWavepacket u m f ((s : ℂ) - star ((η : ℂ) / 2)) kPerp) *
        wedgeWavepacket u m g ((s : ℂ) + (η : ℂ) / 2) kPerp)) (volume : Measure (EuclideanSpace ℝ (Fin n)))
    rw [hneg_k]
    refine integral_congr_ae (ae_of_all _ fun kPerp => ?_)
    dsimp only
    have hsc :
        (∫ s : ℝ, star (star (wedgeWavepacket u m f ((s : ℂ) - star ((η : ℂ) / 2)) kPerp) *
          wedgeWavepacket u m g ((s : ℂ) + (η : ℂ) / 2) kPerp)) =
        (starRingEnd ℂ) (∫ s : ℝ,
          star (wedgeWavepacket u m f ((s : ℂ) - star ((η : ℂ) / 2)) kPerp) *
            wedgeWavepacket u m g ((s : ℂ) + (η : ℂ) / 2) kPerp) := by
      rw [← integral_conj (μ := volume)]
      refine integral_congr_ae (ae_of_all _ fun s => ?_)
      dsimp only
      rw [Complex.star_def]
    exact hsc
  refine ⟨hdiff, hcont, hlower, fun η => ?_⟩
  have hu := hupper η
  refine ⟨?_, hu⟩
  rw [hu, hlower η, ← starRingEnd_apply, inner_conj_symm]

section
set_option maxHeartbeats 800000

private lemma wightman_vacuum_pair_eq {n : ℕ} {ħ m : ℝ} (hħ : 0 ≤ ħ) (hm : 0 < m)
    (f g : 𝓢(Spacetime (n + 1), ℝ)) :
    inner ℂ (DotProduct.fockVacuum volume)
      ((DotProduct.Extension.unitaryWightmanField (n + 1) ħ m hħ hm
          (DotProduct.FeatureDensity.ofRealSchwartz f)
        (DotProduct.Extension.unitaryWightmanField (n + 1) ħ m hħ hm
            (DotProduct.FeatureDensity.ofRealSchwartz g)
          (DotProduct.fockVacuumFin volume))).1) =
    inner ℂ
      (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
        (DotProduct.FeatureDensity.ofRealSchwartz f))
      (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
        (DotProduct.FeatureDensity.ofRealSchwartz g)) := by
  let Ω := DotProduct.fockVacuumFin (volume : Measure (MassShell.Space (n + 1)))
  let Vf := DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
    (DotProduct.FeatureDensity.ofRealSchwartz f)
  let Vg := DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
    (DotProduct.FeatureDensity.ofRealSchwartz g)
  have hg := DotProduct.Extension.unitaryWightmanField_real_formula (n + 1) ħ m hħ hm g Ω
  have hWW := (DotProduct.Extension.unitaryWightmanField_real_formula (n + 1) ħ m hħ hm f _).trans
    (congrArg (DotProduct.contField volume Vf Vf) hg)
  have hw := congrArg (fun y : DotProduct.FiniteParticleFock (volume : Measure (MassShell.Space (n + 1))) =>
    inner ℂ (DotProduct.fockVacuum volume) y.1) hWW
  exact hw.trans (DotProduct.Extension.vacuum_field_pair volume Vf Vg)

/-- Fock Wightman expectation version of the `2π`-KMS boundary values in terms of Paper 1's
`DotProduct.Extension.unitaryWightmanField`. -/
theorem wightman_boost_kms_boundary {n : ℕ} (u : MassShell.Space (n + 1)) (hu : ‖u‖ = 1)
    {ħ m : ℝ} (hħ : 0 ≤ ħ) (hm : 0 < m) (η : ℝ)
    {f g : 𝓢(Spacetime (n + 1), ℝ)} (hf_cs : HasCompactSupport f) (hg_cs : HasCompactSupport g)
    (hf_w : tsupport (f : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u)
    (hg_w : tsupport (g : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u) :
    let W := fun h => DotProduct.Extension.unitaryWightmanField (n + 1) ħ m hħ hm
      (DotProduct.FeatureDensity.ofRealSchwartz h)
    let g_η := lorentzSchwartzReal (DotProduct.directionalBoostLorentz u hu (-η)) g
    unruhTwoPointStrip u ħ m f g (η : ℂ) =
      inner ℂ (DotProduct.fockVacuum volume) (W f (W g_η (DotProduct.fockVacuumFin volume))).1 ∧
    unruhTwoPointStrip u ħ m f g ((η : ℂ) - 2 * Real.pi * Complex.I) =
      inner ℂ (DotProduct.fockVacuum volume) (W g_η (W f (DotProduct.fockVacuumFin volume))).1 := by
  intro W g_η
  have hkms := unruh_kms_two_point u hu hħ hm hf_cs hg_cs hf_w hg_w
  have h1 : inner ℂ (DotProduct.fockVacuum volume) (W f (W g_η (DotProduct.fockVacuumFin volume))).1 =
      inner ℂ
        (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
          (DotProduct.FeatureDensity.ofRealSchwartz f))
        (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
          (DotProduct.FeatureDensity.ofRealSchwartz g_η)) :=
    wightman_vacuum_pair_eq hħ hm f g_η
  have h2 : inner ℂ (DotProduct.fockVacuum volume) (W g_η (W f (DotProduct.fockVacuumFin volume))).1 =
      inner ℂ
        (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
          (DotProduct.FeatureDensity.ofRealSchwartz g_η))
        (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
          (DotProduct.FeatureDensity.ofRealSchwartz f)) :=
    wightman_vacuum_pair_eq hħ hm g_η f
  have hVg :
      DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
        (DotProduct.FeatureDensity.ofRealSchwartz g_η) =
      DotProduct.directionalBoostUnitary n m hm u (-η)
        (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
          (DotProduct.FeatureDensity.ofRealSchwartz g)) :=
    unitaryShellFeature_directionalBoost hħ hm u hu (-η) g
  refine ⟨?_, ?_⟩
  · exact (hkms.2.2.1 η).trans
      ((congrArg (inner ℂ (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
        (DotProduct.FeatureDensity.ofRealSchwartz f))) hVg.symm).trans h1.symm)
  · exact (hkms.2.2.2 η).1.trans
      ((congrArg (fun x => inner ℂ x (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
        (DotProduct.FeatureDensity.ofRealSchwartz f))) hVg.symm).trans h2.symm)

/-- **Exact `2π`-KMS Theorem for Exponential Weyl Correlators (`unruhWeylStrip`):**
`F_Weyl(z) = exp (unruhTwoPointStrip u ħ m f g z)` is holomorphic on `{-2π < Im z < 0}`,
continuous on `{-2π ≤ Im z ≤ 0}`, and matches the Weyl/coherent exponential inner products
at `z = η` and `z = η - 2π i`. -/
theorem unruh_kms_weyl {n : ℕ} (u : MassShell.Space (n + 1)) (hu : ‖u‖ = 1)
    {ħ m : ℝ} (hħ : 0 ≤ ħ) (hm : 0 < m)
    {f g : 𝓢(Spacetime (n + 1), ℝ)} (hf_cs : HasCompactSupport f) (hg_cs : HasCompactSupport g)
    (hf_w : tsupport (f : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u)
    (hg_w : tsupport (g : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u) :
    DifferentiableOn ℂ (unruhWeylStrip u ħ m f g)
        {z : ℂ | -2 * Real.pi < z.im ∧ z.im < 0} ∧
      ContinuousOn (unruhWeylStrip u ħ m f g)
        {z : ℂ | -2 * Real.pi ≤ z.im ∧ z.im ≤ 0} ∧
      (∀ η : ℝ,
        unruhWeylStrip u ħ m f g (η : ℂ) =
          inner ℂ
            (DotProduct.coherentVec volume
              (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
                (DotProduct.FeatureDensity.ofRealSchwartz f)))
            (DotProduct.coherentVec volume
              (DotProduct.directionalBoostUnitary n m hm u (-η)
                (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
                  (DotProduct.FeatureDensity.ofRealSchwartz g))))) ∧
      (∀ η : ℝ,
        unruhWeylStrip u ħ m f g ((η : ℂ) - 2 * Real.pi * Complex.I) =
          inner ℂ
            (DotProduct.coherentVec volume
              (DotProduct.directionalBoostUnitary n m hm u (-η)
                (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
                  (DotProduct.FeatureDensity.ofRealSchwartz g))))
            (DotProduct.coherentVec volume
              (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
                (DotProduct.FeatureDensity.ofRealSchwartz f))) ∧
          unruhWeylStrip u ħ m f g ((η : ℂ) - 2 * Real.pi * Complex.I) =
            star (unruhWeylStrip u ħ m f g (η : ℂ))) := by
  have hkms := unruh_kms_two_point u hu hħ hm hf_cs hg_cs hf_w hg_w
  let Vf := DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
    (DotProduct.FeatureDensity.ofRealSchwartz f)
  let Vg := DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
    (DotProduct.FeatureDensity.ofRealSchwartz g)
  refine ⟨?_, ?_, ?_, ?_⟩
  · exact Complex.differentiable_exp.comp_differentiableOn hkms.1
  · exact Complex.continuous_exp.comp_continuousOn hkms.2.1
  · intro η
    unfold unruhWeylStrip
    exact (congrArg Complex.exp (hkms.2.2.1 η)).trans
      (DotProduct.coherentVec_gram volume Vf (DotProduct.directionalBoostUnitary n m hm u (-η) Vg)).symm
  · intro η
    have hu1 := (hkms.2.2.2 η).1
    have hu2 := (hkms.2.2.2 η).2
    refine ⟨?_, ?_⟩
    · unfold unruhWeylStrip
      exact (congrArg Complex.exp hu1).trans
        (DotProduct.coherentVec_gram volume (DotProduct.directionalBoostUnitary n m hm u (-η) Vg) Vf).symm
    · unfold unruhWeylStrip
      exact (congrArg Complex.exp hu2).trans
        ((congrArg Complex.exp (starRingEnd_apply _).symm).trans
          ((Complex.exp_conj _).trans (starRingEnd_apply _)))

end

/-- **Unruh Temperature Scaling (`β_U = 2π / a`):**
Evaluating along the uniformly accelerated Rindler proper-time parameter `z = a * w` (`a > 0`)
rescales the KMS strip width from `2π` to `β_U = 2π / a`, corresponding to Unruh temperature
`T_U = a / (2π)`. -/
theorem unruh_temperature_scaling {n : ℕ} (u : MassShell.Space (n + 1)) (hu : ‖u‖ = 1)
    {ħ m a : ℝ} (hħ : 0 ≤ ħ) (hm : 0 < m) (ha : 0 < a)
    {f g : 𝓢(Spacetime (n + 1), ℝ)} (hf_cs : HasCompactSupport f) (hg_cs : HasCompactSupport g)
    (hf_w : tsupport (f : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u)
    (hg_w : tsupport (g : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u) :
    DifferentiableOn ℂ (rindlerTwoPointStrip u ħ m a f g)
        {w : ℂ | -unruhInverseTemp a < w.im ∧ w.im < 0} ∧
      ContinuousOn (rindlerTwoPointStrip u ħ m a f g)
        {w : ℂ | -unruhInverseTemp a ≤ w.im ∧ w.im ≤ 0} ∧
      (∀ τ : ℝ,
        rindlerTwoPointStrip u ħ m a f g (τ : ℂ) =
          inner ℂ
            (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
              (DotProduct.FeatureDensity.ofRealSchwartz f))
            (DotProduct.directionalBoostUnitary n m hm u (-(a * τ))
              (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
                (DotProduct.FeatureDensity.ofRealSchwartz g)))) ∧
      (∀ τ : ℝ,
        rindlerTwoPointStrip u ħ m a f g ((τ : ℂ) - (unruhInverseTemp a : ℂ) * Complex.I) =
          inner ℂ
            (DotProduct.directionalBoostUnitary n m hm u (-(a * τ))
              (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
                (DotProduct.FeatureDensity.ofRealSchwartz g)))
            (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ hm
              (DotProduct.FeatureDensity.ofRealSchwartz f)) ∧
          rindlerTwoPointStrip u ħ m a f g ((τ : ℂ) - (unruhInverseTemp a : ℂ) * Complex.I) =
            star (rindlerTwoPointStrip u ħ m a f g (τ : ℂ))) := by
  obtain ⟨hdiff, hcont, hlower, hupper⟩ := unruh_kms_two_point u hu hħ hm hf_cs hg_cs hf_w hg_w
  have hlin : Differentiable ℂ (fun w : ℂ => (a : ℂ) * w) :=
    (differentiable_const _).mul differentiable_id
  have him_eq (w : ℂ) : ((a : ℂ) * w).im = a * w.im := by
    simp [Complex.mul_im]
  have hmaps_open : Set.MapsTo (fun w : ℂ => (a : ℂ) * w)
      {w : ℂ | -unruhInverseTemp a < w.im ∧ w.im < 0}
      {z : ℂ | -2 * Real.pi < z.im ∧ z.im < 0} := by
    intro w ⟨hw1, hw2⟩
    change -2 * Real.pi < ((a : ℂ) * w).im ∧ ((a : ℂ) * w).im < 0
    rw [him_eq]
    have hmul1 : -2 * Real.pi < a * w.im := by
      have := mul_lt_mul_of_pos_left hw1 ha
      have hβ : a * (-unruhInverseTemp a) = -2 * Real.pi := by
        unfold unruhInverseTemp; field_simp [ha.ne']
      linarith
    exact ⟨hmul1, mul_neg_of_pos_of_neg ha hw2⟩
  have hmaps_closed : Set.MapsTo (fun w : ℂ => (a : ℂ) * w)
      {w : ℂ | -unruhInverseTemp a ≤ w.im ∧ w.im ≤ 0}
      {z : ℂ | -2 * Real.pi ≤ z.im ∧ z.im ≤ 0} := by
    intro w ⟨hw1, hw2⟩
    change -2 * Real.pi ≤ ((a : ℂ) * w).im ∧ ((a : ℂ) * w).im ≤ 0
    rw [him_eq]
    have hmul1 : -2 * Real.pi ≤ a * w.im := by
      have := mul_le_mul_of_nonneg_left hw1 ha.le
      have hβ : a * (-unruhInverseTemp a) = -2 * Real.pi := by
        unfold unruhInverseTemp; field_simp [ha.ne']
      linarith
    exact ⟨hmul1, mul_nonpos_of_nonneg_of_nonpos ha.le hw2⟩
  refine ⟨hdiff.comp hlin.differentiableOn hmaps_open,
    hcont.comp hlin.continuous.continuousOn hmaps_closed, fun τ => ?_, fun τ => ?_⟩
  · simpa only [rindlerTwoPointStrip, ← Complex.ofReal_mul] using hlower (a * τ)
  · have harg : (a : ℂ) * ((τ : ℂ) - (unruhInverseTemp a : ℂ) * Complex.I) =
        ((a * τ : ℝ) : ℂ) - 2 * Real.pi * Complex.I := by
      unfold unruhInverseTemp
      push_cast
      have hne : (a : ℂ) ≠ 0 := Complex.ofReal_ne_zero.mpr ha.ne'
      field_simp [hne]
    rw [rindlerTwoPointStrip, harg]
    simpa only [rindlerTwoPointStrip, ← Complex.ofReal_mul] using hupper (a * τ)

/-- Exact contour-shifted half-turn identity for Rindler rapidity Fourier modes:
`star (rindlerMode u m f (-κ) (-kPerp)) = exp (π κ) * rindlerMode u m f κ kPerp`. -/
theorem rindlerMode_half_turn {n : ℕ} (u : MassShell.Space (n + 1)) (hu : ‖u‖ = 1)
    {m : ℝ} (hm : 0 < m)
    {f : 𝓢(Spacetime (n + 1), ℝ)} (hf_cs : HasCompactSupport f)
    (hf_w : tsupport (f : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u)
    (κ : ℝ) (kPerp : EuclideanSpace ℝ (Fin n)) :
    star (rindlerMode u m f (-κ) (-kPerp)) =
      Real.exp (Real.pi * κ) * rindlerMode u m f κ kPerp := by
  obtain ⟨C, hC, hB⟩ := wedgeWavepacket_factor_decay_bound u hu hm hf_cs hf_w
  let C_k : ℝ := C * (1 + ‖kPerp‖) ^ (-((n + 2 : ℕ) : ℝ))
  have hCk_nn : 0 ≤ C_k := mul_nonneg hC (by positivity)
  let F : ℂ → ℂ := fun z =>
    Complex.exp (-Complex.I * (κ : ℂ) * z) * wedgeWavepacket u m f z kPerp
  have hF_diff : Differentiable ℂ F :=
    (Complex.differentiable_exp.comp ((differentiable_const _).mul differentiable_id)).mul
      (wedgeWavepacket_differentiable u m f.continuous hf_cs kPerp)
  let M_κ : ℝ := max 1 (Real.exp (-Real.pi * κ))
  have hMκ_pos : 0 < M_κ := lt_of_lt_of_le zero_lt_one (le_max_left _ _)
  have hF_bound : ∀ (s θ : ℝ), θ ∈ Set.Icc (-Real.pi) 0 →
      ‖F ((s : ℂ) + (θ : ℂ) * Complex.I)‖ ≤ M_κ * C_k * (1 + s ^ 2)⁻¹ := by
    intro s θ hθ
    have him : ((s : ℂ) + (θ : ℂ) * Complex.I).im ∈ Set.Icc (-Real.pi) 0 := by
      simpa [Complex.add_im, Complex.mul_im] using hθ
    have hre : ((s : ℂ) + (θ : ℂ) * Complex.I).re = s := by
      simp [Complex.add_re, Complex.mul_re]
    have hexp_norm : ‖Complex.exp (-Complex.I * (κ : ℂ) * ((s : ℂ) + (θ : ℂ) * Complex.I))‖ ≤ M_κ := by
      rw [Complex.norm_exp]
      have hre_exp : (-Complex.I * (κ : ℂ) * ((s : ℂ) + (θ : ℂ) * Complex.I)).re = κ * θ := by
        simp [Complex.mul_re, Complex.mul_im]
      rw [hre_exp]
      rcases le_total 0 κ with hκ | hκ
      · have hle0 : κ * θ ≤ 0 := mul_nonpos_of_nonneg_of_nonpos hκ hθ.2
        exact (Real.exp_le_one_iff.mpr hle0).trans (le_max_left _ _)
      · have hle : κ * θ ≤ -Real.pi * κ := by
          nlinarith [hθ.1]
        exact (Real.exp_le_exp.mpr hle).trans (le_max_right _ _)
    have hW := hB him kPerp
    rw [hre] at hW
    dsimp [F]
    rw [norm_mul]
    calc ‖Complex.exp (-Complex.I * (κ : ℂ) * ((s : ℂ) + (θ : ℂ) * Complex.I))‖ *
          ‖wedgeWavepacket u m f ((s : ℂ) + (θ : ℂ) * Complex.I) kPerp‖
        ≤ M_κ * (C_k * (1 + s ^ 2)⁻¹) := mul_le_mul hexp_norm hW (norm_nonneg _) hMκ_pos.le
      _ = M_κ * C_k * (1 + s ^ 2)⁻¹ := by ring
  have hbot_int : Integrable (fun s : ℝ => F (s : ℂ)) := by
    refine ((integrable_inv_one_add_sq.const_mul (M_κ * C_k))).mono'
      (hF_diff.continuous.comp Complex.continuous_ofReal).aestronglyMeasurable
      (ae_of_all _ fun s => ?_)
    have hb := hF_bound s 0 ⟨by linarith [Real.pi_pos], le_rfl⟩
    simpa using hb
  have htop_int : Integrable (fun s : ℝ => F ((s : ℂ) - Real.pi * Complex.I)) := by
    have hcont : Continuous (fun s : ℝ => F ((s : ℂ) - Real.pi * Complex.I)) :=
      hF_diff.continuous.comp (Complex.continuous_ofReal.sub continuous_const)
    refine ((integrable_inv_one_add_sq.const_mul (M_κ * C_k))).mono' hcont.aestronglyMeasurable
      (ae_of_all _ fun s => ?_)
    have hb := hF_bound s (-Real.pi) ⟨le_rfl, by linarith [Real.pi_pos]⟩
    have heq : (s : ℂ) + ((-Real.pi : ℝ) : ℂ) * Complex.I = (s : ℂ) - Real.pi * Complex.I := by
      push_cast; ring
    simpa only [heq] using hb
  have hrect : ∀ R : ℝ, 0 ≤ R →
      ‖(∫ s in (-R)..R, F (s : ℂ)) - ∫ s in (-R)..R, F ((s : ℂ) - Real.pi * Complex.I)‖ ≤
        2 * Real.pi * (M_κ * C_k) * (1 + R ^ 2)⁻¹ := by
    intro R hR
    have hcauchy := Complex.integral_boundary_rect_eq_zero_of_differentiableOn F
      ((-R : ℂ) - Real.pi * Complex.I) (R : ℂ) hF_diff.differentiableOn
    simp only [Complex.sub_re, Complex.neg_re, Complex.ofReal_re, Complex.mul_re,
      Complex.I_re, mul_zero, Complex.I_im, sub_zero, Complex.sub_im, Complex.neg_im,
      Complex.ofReal_im, neg_zero, Complex.mul_im, add_zero, zero_sub,
      smul_eq_mul, mul_one] at hcauchy
    have hrearr :
        (∫ s in (-R)..R, F (s : ℂ)) - (∫ s in (-R)..R, F ((s : ℂ) - Real.pi * Complex.I)) =
          Complex.I * (∫ θ in (-Real.pi)..0, F ((R : ℂ) + (θ : ℂ) * Complex.I)) -
            Complex.I * (∫ θ in (-Real.pi)..0, F ((-R : ℂ) + (θ : ℂ) * Complex.I)) := by
      have htop_eq : (∫ x in (-R)..R, F ((x : ℂ) + ((-Real.pi : ℝ) : ℂ) * Complex.I)) =
          ∫ s in (-R)..R, F ((s : ℂ) - Real.pi * Complex.I) := by
        refine intervalIntegral.integral_congr fun s _ => ?_
        congr 1; push_cast; ring
      have hbot_eq : (∫ x in (-R)..R, F ((x : ℂ) + ((0 : ℝ) : ℂ) * Complex.I)) =
          ∫ s in (-R)..R, F (s : ℂ) := by
        refine intervalIntegral.integral_congr fun s _ => ?_
        simp
      have hleft_eq : (∫ y in (-Real.pi)..0, F (((-R : ℝ) : ℂ) + (y : ℂ) * Complex.I)) =
          ∫ θ in (-Real.pi)..0, F ((-R : ℂ) + (θ : ℂ) * Complex.I) := by
        refine intervalIntegral.integral_congr fun θ _ => ?_
        simp
      rw [htop_eq, hbot_eq, hleft_eq] at hcauchy
      linear_combination -hcauchy
    rw [hrearr]
    have hpi_le : -Real.pi ≤ 0 := by linarith [Real.pi_pos]
    have hright : ‖∫ θ in (-Real.pi)..0, F ((R : ℂ) + (θ : ℂ) * Complex.I)‖ ≤
        Real.pi * (M_κ * C_k * (1 + R ^ 2)⁻¹) := by
      have hb : ∀ θ ∈ Set.uIoc (-Real.pi) 0,
          ‖F ((R : ℂ) + (θ : ℂ) * Complex.I)‖ ≤ M_κ * C_k * (1 + R ^ 2)⁻¹ := fun θ hθ => by
        rw [Set.uIoc_of_le hpi_le] at hθ
        exact hF_bound R θ ⟨hθ.1.le, hθ.2⟩
      have h := intervalIntegral.norm_integral_le_of_norm_le_const hb
      simpa only [sub_neg_eq_add, zero_add, abs_of_pos Real.pi_pos, mul_comm] using h
    have hleft : ‖∫ θ in (-Real.pi)..0, F ((-R : ℂ) + (θ : ℂ) * Complex.I)‖ ≤
        Real.pi * (M_κ * C_k * (1 + R ^ 2)⁻¹) := by
      have hb : ∀ θ ∈ Set.uIoc (-Real.pi) 0,
          ‖F ((-R : ℂ) + (θ : ℂ) * Complex.I)‖ ≤ M_κ * C_k * (1 + R ^ 2)⁻¹ := fun θ hθ => by
        rw [Set.uIoc_of_le hpi_le] at hθ
        have hb' := hF_bound (-R) θ ⟨hθ.1.le, hθ.2⟩
        simpa only [Complex.ofReal_neg, even_two, Even.neg_pow] using hb'
      have h := intervalIntegral.norm_integral_le_of_norm_le_const hb
      simpa only [sub_neg_eq_add, zero_add, abs_of_pos Real.pi_pos, mul_comm] using h
    calc ‖Complex.I * (∫ θ in (-Real.pi)..0, F ((R : ℂ) + (θ : ℂ) * Complex.I)) -
            Complex.I * (∫ θ in (-Real.pi)..0, F ((-R : ℂ) + (θ : ℂ) * Complex.I))‖
        ≤ ‖Complex.I * (∫ θ in (-Real.pi)..0, F ((R : ℂ) + (θ : ℂ) * Complex.I))‖ +
            ‖Complex.I * (∫ θ in (-Real.pi)..0, F ((-R : ℂ) + (θ : ℂ) * Complex.I))‖ :=
          norm_sub_le _ _
      _ = ‖∫ θ in (-Real.pi)..0, F ((R : ℂ) + (θ : ℂ) * Complex.I)‖ +
            ‖∫ θ in (-Real.pi)..0, F ((-R : ℂ) + (θ : ℂ) * Complex.I)‖ := by
          simp
      _ ≤ Real.pi * (M_κ * C_k * (1 + R ^ 2)⁻¹) + Real.pi * (M_κ * C_k * (1 + R ^ 2)⁻¹) :=
          add_le_add hright hleft
      _ = 2 * Real.pi * (M_κ * C_k) * (1 + R ^ 2)⁻¹ := by ring
  have htend_bot : Tendsto (fun R : ℝ => ∫ s in (-R)..R, F (s : ℂ)) atTop
      (𝓝 (∫ s : ℝ, F (s : ℂ))) :=
    intervalIntegral_tendsto_integral hbot_int tendsto_neg_atTop_atBot tendsto_id
  have htend_top : Tendsto (fun R : ℝ => ∫ s in (-R)..R, F ((s : ℂ) - Real.pi * Complex.I)) atTop
      (𝓝 (∫ s : ℝ, F ((s : ℂ) - Real.pi * Complex.I))) :=
    intervalIntegral_tendsto_integral htop_int tendsto_neg_atTop_atBot tendsto_id
  have htend_diff : Tendsto (fun R : ℝ =>
      (∫ s in (-R)..R, F (s : ℂ)) - ∫ s in (-R)..R, F ((s : ℂ) - Real.pi * Complex.I)) atTop
      (𝓝 ((∫ s : ℝ, F (s : ℂ)) - ∫ s : ℝ, F ((s : ℂ) - Real.pi * Complex.I))) :=
    htend_bot.sub htend_top
  have htend_bound : Tendsto (fun R : ℝ => 2 * Real.pi * (M_κ * C_k) * (1 + R ^ 2)⁻¹) atTop
      (𝓝 0) := by
    have hinv : Tendsto (fun R : ℝ => (1 + R ^ 2)⁻¹) atTop (𝓝 0) := by
      refine tendsto_inv_atTop_zero.comp ?_
      exact tendsto_const_nhds.add_atTop (tendsto_pow_atTop (by norm_num))
    simpa only [mul_zero] using hinv.const_mul (2 * Real.pi * (M_κ * C_k))
  have hzero_norm : ‖(∫ s : ℝ, F (s : ℂ)) - ∫ s : ℝ, F ((s : ℂ) - Real.pi * Complex.I)‖ ≤ 0 := by
    refine le_of_tendsto_of_tendsto htend_diff.norm htend_bound ?_
    filter_upwards [eventually_ge_atTop (0 : ℝ)] with R hR
    exact hrect R hR
  have hcontour : (∫ s : ℝ, F (s : ℂ)) = ∫ s : ℝ, F ((s : ℂ) - Real.pi * Complex.I) :=
    sub_eq_zero.mp (norm_le_zero_iff.mp hzero_norm)
  have hbot_val : (∫ s : ℝ, F (s : ℂ)) = rindlerMode u m f κ kPerp := rfl
  have htop_val : (∫ s : ℝ, F ((s : ℂ) - Real.pi * Complex.I)) =
      (Real.exp (-Real.pi * κ) : ℂ) * star (rindlerMode u m f (-κ) (-kPerp)) := by
    unfold rindlerMode
    change _ = (Real.exp (-Real.pi * κ) : ℂ) * (starRingEnd ℂ) (∫ s : ℝ, _)
    rw [← integral_conj, ← integral_const_mul]
    refine integral_congr_ae (ae_of_all _ fun s => ?_)
    dsimp [F]
    rw [bisognano_wichmann_half_turn, Complex.star_def]
    have hexp_eq : Complex.exp (-Complex.I * (κ : ℂ) * ((s : ℂ) - Real.pi * Complex.I)) =
        (Real.exp (-Real.pi * κ) : ℂ) *
          (starRingEnd ℂ) (Complex.exp (-Complex.I * ((-κ : ℝ) : ℂ) * (s : ℂ))) := by
      rw [← Complex.exp_conj, Complex.ofReal_exp, ← Complex.exp_add]
      congr 1
      simp only [map_mul, map_neg, Complex.conj_I, Complex.conj_ofReal]
      push_cast
      linear_combination (Real.pi * (κ : ℂ)) * Complex.I_sq
    rw [hexp_eq]
    simp only [map_mul, mul_assoc]
  rw [hbot_val, htop_val] at hcontour
  have hcancel : (Real.exp (Real.pi * κ) : ℂ) * (Real.exp (-Real.pi * κ) : ℂ) = 1 := by
    have hadd : Real.pi * κ + -Real.pi * κ = 0 := by ring
    rw [← Complex.ofReal_mul, ← Real.exp_add, hadd, Real.exp_zero, Complex.ofReal_one]
  calc star (rindlerMode u m f (-κ) (-kPerp))
      = ((Real.exp (Real.pi * κ) : ℂ) * (Real.exp (-Real.pi * κ) : ℂ)) *
          star (rindlerMode u m f (-κ) (-kPerp)) := by rw [hcancel, one_mul]
    _ = (Real.exp (Real.pi * κ) : ℂ) *
          ((Real.exp (-Real.pi * κ) : ℂ) * star (rindlerMode u m f (-κ) (-kPerp))) := by ring
    _ = Real.exp (Real.pi * κ) * rindlerMode u m f κ kPerp := by
        rw [← hcontour]

/-- **Planck Detailed Balance for Rindler Modes:**
`‖rindlerMode u m f (-κ) (-kPerp)‖ ^ 2 = exp (2π κ) * ‖rindlerMode u m f κ kPerp‖ ^ 2`. -/
theorem unruh_planck_detailed_balance {n : ℕ} (u : MassShell.Space (n + 1)) (hu : ‖u‖ = 1)
    {m : ℝ} (hm : 0 < m)
    {f : 𝓢(Spacetime (n + 1), ℝ)} (hf_cs : HasCompactSupport f)
    (hf_w : tsupport (f : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u)
    (κ : ℝ) (kPerp : EuclideanSpace ℝ (Fin n)) :
    ‖rindlerMode u m f (-κ) (-kPerp)‖ ^ 2 =
      Real.exp (2 * Real.pi * κ) * ‖rindlerMode u m f κ kPerp‖ ^ 2 := by
  have h := congrArg (fun z : ℂ => ‖z‖ ^ 2) (rindlerMode_half_turn u hu hm hf_cs hf_w κ kPerp)
  rw [norm_star, norm_mul, Complex.norm_real,
    Real.norm_of_nonneg (Real.exp_pos _).le, mul_pow, ← Real.exp_nat_mul] at h
  have hexp : Real.exp ((2 : ℕ) * (Real.pi * κ)) = Real.exp (2 * Real.pi * κ) := by
    congr 1
    push_cast
    ring
  rwa [hexp] at h

/-- Accelerated Rindler proper-frequency detailed balance at inverse Unruh temperature
`β_U = 2π / a`:
`‖rindlerFreqMode u m a f (-ω) (-kPerp)‖ ^ 2 = exp (β_U ω) * ‖rindlerFreqMode u m a f ω kPerp‖ ^ 2`. -/
theorem unruh_planck_detailed_balance_accel {n : ℕ} (u : MassShell.Space (n + 1)) (hu : ‖u‖ = 1)
    {m a : ℝ} (hm : 0 < m) (_ha : 0 < a)
    {f : 𝓢(Spacetime (n + 1), ℝ)} (hf_cs : HasCompactSupport f)
    (hf_w : tsupport (f : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u)
    (ω : ℝ) (kPerp : EuclideanSpace ℝ (Fin n)) :
    ‖rindlerFreqMode u m a f (-ω) (-kPerp)‖ ^ 2 =
      Real.exp (unruhInverseTemp a * ω) * ‖rindlerFreqMode u m a f ω kPerp‖ ^ 2 := by
  unfold rindlerFreqMode
  rw [neg_div]
  have h := unruh_planck_detailed_balance u hu hm hf_cs hf_w (ω / a) kPerp
  have hexp : 2 * Real.pi * (ω / a) = unruhInverseTemp a * ω := by
    unfold unruhInverseTemp; ring
  rwa [hexp] at h

/-- **Bose–Einstein / Planck Occupation Law at the Unruh Temperature:**
For positive Rindler rapidity frequency `κ > 0`, the Bogoliubov occupation ratio
`|β|² / (|α|² - |β|²)` equals `(exp(2π κ) - 1)⁻¹`. -/
theorem unruh_planck_occupation {n : ℕ} (u : MassShell.Space (n + 1)) (hu : ‖u‖ = 1)
    {m : ℝ} (hm : 0 < m)
    {f : 𝓢(Spacetime (n + 1), ℝ)} (hf_cs : HasCompactSupport f)
    (hf_w : tsupport (f : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u)
    {κ : ℝ} (hκ : 0 < κ) (kPerp : EuclideanSpace ℝ (Fin n))
    (hne : rindlerMode u m f κ kPerp ≠ 0) :
    ‖rindlerMode u m f κ kPerp‖ ^ 2 /
        (‖rindlerMode u m f (-κ) (-kPerp)‖ ^ 2 - ‖rindlerMode u m f κ kPerp‖ ^ 2) =
      (Real.exp (2 * Real.pi * κ) - 1)⁻¹ := by
  rw [unruh_planck_detailed_balance u hu hm hf_cs hf_w κ kPerp]
  have hb_pos : 0 < ‖rindlerMode u m f κ kPerp‖ ^ 2 := sq_pos_of_pos (norm_pos_iff.mpr hne)
  have hexp_gt : 1 < Real.exp (2 * Real.pi * κ) :=
    Real.one_lt_exp_iff.mpr (mul_pos (mul_pos two_pos Real.pi_pos) hκ)
  have hsub_ne : Real.exp (2 * Real.pi * κ) - 1 ≠ 0 := sub_ne_zero.mpr hexp_gt.ne'
  field_simp [hb_pos.ne', hsub_ne]

end UnruhKMS

end DotProduct.QuantumInfo


