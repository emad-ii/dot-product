import QuantumInfo.Basic
import QuantumInfo.BosonicEntropy

/-!
# Massive Lattice Ground State & Entanglement Area Law

This module proves exponential spatial decay of the resolvent, inverse square root, and
square root of the massive graph Laplacian `(L + m^2 I)` on any finite bounded-degree graph,
and derives an entanglement entropy boundary law (`subregionEntropy_le_boundary_sum`) and a
size-independent 1D chain area law (`chain_entanglement_area_law`).
-/

namespace DotProduct.QuantumInfo

open Matrix Finset
open scoped Matrix.Norms.L2Operator MatrixOrder RealInnerProductSpace

section GraphLaplacian

variable {V : Type*} [Fintype V] [DecidableEq V]

/-- Graph Laplacian `L = D - A` of a finite simple graph `G`, with `L u u = G.degree u`,
`L u v = -1` if `G.Adj u v`, and `0` otherwise. -/
def graphLaplacian (G : SimpleGraph V) [DecidableRel G.Adj] : Matrix V V ℝ :=
  G.lapMatrix ℝ

/-- Massive precision matrix `A = L + m^2 • 1` on a finite simple graph `G`. -/
def massivePrecision (G : SimpleGraph V) [DecidableRel G.Adj] (m : ℝ) : Matrix V V ℝ :=
  graphLaplacian G + (m ^ 2) • (1 : Matrix V V ℝ)

/-- Shifted hopping matrix `M = Δ • 1 - L` used for Neumann and binomial expansions. -/
def shiftedHop (G : SimpleGraph V) [DecidableRel G.Adj] (Δ : ℝ) : Matrix V V ℝ :=
  Δ • (1 : Matrix V V ℝ) - graphLaplacian G

lemma graphLaplacian_apply (G : SimpleGraph V) [DecidableRel G.Adj] (u v : V) :
    graphLaplacian G u v =
      if u = v then (G.degree u : ℝ) else if G.Adj u v then -1 else 0 := by
  unfold graphLaplacian SimpleGraph.lapMatrix SimpleGraph.degMatrix SimpleGraph.adjMatrix
  by_cases huv : u = v
  · subst huv
    simp
  · by_cases hadj : G.Adj u v <;> simp [huv, hadj]

@[simp]
lemma graphLaplacian_apply_self (G : SimpleGraph V) [DecidableRel G.Adj] (u : V) :
    graphLaplacian G u u = (G.degree u : ℝ) := by
  simp [graphLaplacian_apply]

lemma graphLaplacian_apply_adj (G : SimpleGraph V) [DecidableRel G.Adj] {u v : V}
    (h : G.Adj u v) : graphLaplacian G u v = -1 := by
  have hne : u ≠ v := h.ne
  simp [graphLaplacian_apply, hne, h]

lemma graphLaplacian_apply_of_ne_not_adj (G : SimpleGraph V) [DecidableRel G.Adj] {u v : V}
    (hne : u ≠ v) (hnadj : ¬ G.Adj u v) : graphLaplacian G u v = 0 := by
  simp [graphLaplacian_apply, hne, hnadj]

theorem graphLaplacian_isSymm (G : SimpleGraph V) [DecidableRel G.Adj] :
    (graphLaplacian G).IsSymm :=
  G.isSymm_lapMatrix ℝ

theorem graphLaplacian_isHermitian (G : SimpleGraph V) [DecidableRel G.Adj] :
    (graphLaplacian G).IsHermitian :=
  G.isHermitian_lapMatrix ℝ

theorem graphLaplacian_quadForm_eq (G : SimpleGraph V) [DecidableRel G.Adj] (x : V → ℝ) :
    x ⬝ᵥ (graphLaplacian G *ᵥ x) =
      (∑ u : V, ∑ v : V, if G.Adj u v then (x u - x v) ^ 2 else 0) / 2 := by
  simpa [graphLaplacian, Matrix.toLinearMap₂'_apply'] using G.lapMatrix_toLinearMap₂' ℝ x

theorem graphLaplacian_posSemidef (G : SimpleGraph V) [DecidableRel G.Adj] :
    (graphLaplacian G).PosSemidef :=
  G.posSemidef_lapMatrix ℝ

theorem graphLaplacian_le_two_deg (G : SimpleGraph V) [DecidableRel G.Adj] {Δ : ℝ}
    (hdeg : ∀ v, (G.degree v : ℝ) ≤ Δ) (x : V → ℝ) :
    0 ≤ x ⬝ᵥ (graphLaplacian G *ᵥ x) ∧
      x ⬝ᵥ (graphLaplacian G *ᵥ x) ≤ 2 * Δ * (x ⬝ᵥ x) := by
  have h0 : 0 ≤ x ⬝ᵥ (graphLaplacian G *ᵥ x) := by
    rw [graphLaplacian_quadForm_eq]
    positivity
  refine ⟨h0, ?_⟩
  rw [graphLaplacian_quadForm_eq]
  have hsq : ∀ u v : V,
      (if G.Adj u v then (x u - x v) ^ 2 else 0) ≤
        if G.Adj u v then 2 * (x u ^ 2 + x v ^ 2) else 0 := by
    intro u v
    split_ifs
    · nlinarith [sq_nonneg (x u + x v)]
    · exact le_rfl
  have hsum1 :
      (∑ u : V, ∑ v : V, if G.Adj u v then (x u - x v) ^ 2 else 0) ≤
        ∑ u : V, ∑ v : V, if G.Adj u v then 2 * (x u ^ 2 + x v ^ 2) else 0 :=
    Finset.sum_le_sum fun u _ => Finset.sum_le_sum fun v _ => hsq u v
  have hL :
      (∑ u : V, ∑ v : V, if G.Adj u v then x u ^ 2 else 0) =
        ∑ u : V, (G.degree u : ℝ) * x u ^ 2 := by
    refine Finset.sum_congr rfl fun u _ => ?_
    rw [G.degree_eq_sum_if_adj, Finset.sum_mul]
    refine Finset.sum_congr rfl fun v _ => ?_
    split_ifs <;> ring
  have hR :
      (∑ u : V, ∑ v : V, if G.Adj u v then x v ^ 2 else 0) =
        ∑ v : V, (G.degree v : ℝ) * x v ^ 2 := by
    rw [Finset.sum_comm]
    refine Finset.sum_congr rfl fun v _ => ?_
    rw [G.degree_eq_sum_if_adj, Finset.sum_mul]
    refine Finset.sum_congr rfl fun u _ => ?_
    by_cases h : G.Adj v u
    · simp [h, (G.adj_comm v u).mp h]
    · simp [h, mt (G.adj_comm u v).mp h]
  have hsplit :
      (∑ u : V, ∑ v : V, if G.Adj u v then 2 * (x u ^ 2 + x v ^ 2) else 0) =
        2 * ((∑ u : V, (G.degree u : ℝ) * x u ^ 2) +
          ∑ v : V, (G.degree v : ℝ) * x v ^ 2) := by
    calc
      (∑ u : V, ∑ v : V, if G.Adj u v then 2 * (x u ^ 2 + x v ^ 2) else 0)
          = ∑ u : V, ∑ v : V,
              ((if G.Adj u v then 2 * x u ^ 2 else 0) +
                (if G.Adj u v then 2 * x v ^ 2 else 0)) := by
            refine Finset.sum_congr rfl fun u _ => Finset.sum_congr rfl fun v _ => ?_
            split_ifs <;> ring
      _ = (∑ u : V, ∑ v : V, if G.Adj u v then 2 * x u ^ 2 else 0) +
            (∑ u : V, ∑ v : V, if G.Adj u v then 2 * x v ^ 2 else 0) := by
            simp_rw [Finset.sum_add_distrib]
      _ = 2 * ((∑ u : V, ∑ v : V, if G.Adj u v then x u ^ 2 else 0) +
              (∑ u : V, ∑ v : V, if G.Adj u v then x v ^ 2 else 0)) := by
            have ha : (∑ u : V, ∑ v : V, if G.Adj u v then 2 * x u ^ 2 else 0) =
                2 * ∑ u : V, ∑ v : V, if G.Adj u v then x u ^ 2 else 0 := by
              rw [Finset.mul_sum]
              refine Finset.sum_congr rfl fun u _ => ?_
              rw [Finset.mul_sum]
              refine Finset.sum_congr rfl fun v _ => by split_ifs <;> ring
            have hb : (∑ u : V, ∑ v : V, if G.Adj u v then 2 * x v ^ 2 else 0) =
                2 * ∑ u : V, ∑ v : V, if G.Adj u v then x v ^ 2 else 0 := by
              rw [Finset.mul_sum]
              refine Finset.sum_congr rfl fun u _ => ?_
              rw [Finset.mul_sum]
              refine Finset.sum_congr rfl fun v _ => by split_ifs <;> ring
            rw [ha, hb, mul_add]
      _ = 2 * ((∑ u : V, (G.degree u : ℝ) * x u ^ 2) +
              ∑ v : V, (G.degree v : ℝ) * x v ^ 2) := by
            rw [hL, hR]
  have hdeg_sum : (∑ u : V, (G.degree u : ℝ) * x u ^ 2) ≤ Δ * (x ⬝ᵥ x) := by
    simp only [dotProduct, Finset.mul_sum]
    refine Finset.sum_le_sum fun u _ => ?_
    calc (G.degree u : ℝ) * x u ^ 2 ≤ Δ * x u ^ 2 :=
          mul_le_mul_of_nonneg_right (hdeg u) (sq_nonneg _)
      _ = Δ * (x u * x u) := by ring
  linarith

theorem graphLaplacian_le_two_deg_euclidean (G : SimpleGraph V) [DecidableRel G.Adj] {Δ : ℝ}
    (hdeg : ∀ v, (G.degree v : ℝ) ≤ Δ) (x : EuclideanSpace ℝ V) :
    0 ≤ x.ofLp ⬝ᵥ (graphLaplacian G *ᵥ x.ofLp) ∧
      x.ofLp ⬝ᵥ (graphLaplacian G *ᵥ x.ofLp) ≤ 2 * Δ * ‖x‖ ^ 2 := by
  have hnorm : ‖x‖ ^ 2 = x.ofLp ⬝ᵥ x.ofLp := by
    rw [EuclideanSpace.norm_sq_eq]
    simp [dotProduct, sq]
  rw [hnorm]
  exact graphLaplacian_le_two_deg G hdeg x.ofLp

theorem massivePrecision_isSymm (G : SimpleGraph V) [DecidableRel G.Adj] (m : ℝ) :
    (massivePrecision G m).IsSymm := by
  unfold massivePrecision
  exact (graphLaplacian_isSymm G).add ((Matrix.isSymm_one).smul _)

theorem massivePrecision_isHermitian (G : SimpleGraph V) [DecidableRel G.Adj] (m : ℝ) :
    (massivePrecision G m).IsHermitian :=
  massivePrecision_isSymm G m

theorem massivePrecision_posDef (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ}
    (hm : 0 < m) : (massivePrecision G m).PosDef := by
  have hm2 : 0 < m ^ 2 := sq_pos_of_pos hm
  have hsmul : ((m ^ 2) • (1 : Matrix V V ℝ)).PosDef :=
    Matrix.PosDef.one.smul hm2
  rw [massivePrecision, add_comm]
  exact hsmul.add_posSemidef (graphLaplacian_posSemidef G)

theorem massivePrecision_quadForm_ge (G : SimpleGraph V) [DecidableRel G.Adj] (m : ℝ)
    (x : V → ℝ) :
    m ^ 2 * (x ⬝ᵥ x) ≤ x ⬝ᵥ (massivePrecision G m *ᵥ x) := by
  have hL := (graphLaplacian_posSemidef G).dotProduct_mulVec_nonneg x
  simp only [massivePrecision, add_mulVec, dotProduct_add, smul_mulVec, one_mulVec,
    dotProduct_smul, smul_eq_mul, star_trivial] at hL ⊢
  linarith

lemma shiftedHop_isSymm (G : SimpleGraph V) [DecidableRel G.Adj] (Δ : ℝ) :
    (shiftedHop G Δ).IsSymm := by
  unfold shiftedHop
  exact ((Matrix.isSymm_one).smul _).sub (graphLaplacian_isSymm G)

lemma shiftedHop_isHermitian (G : SimpleGraph V) [DecidableRel G.Adj] (Δ : ℝ) :
    (shiftedHop G Δ).IsHermitian :=
  shiftedHop_isSymm G Δ

lemma shiftedHop_apply_of_ne_not_adj (G : SimpleGraph V) [DecidableRel G.Adj] (Δ : ℝ)
    {u v : V} (hne : u ≠ v) (hnadj : ¬ G.Adj u v) : shiftedHop G Δ u v = 0 := by
  simp [shiftedHop, hne, graphLaplacian_apply_of_ne_not_adj G hne hnadj]

lemma massivePrecision_eq_sub_shiftedHop (G : SimpleGraph V) [DecidableRel G.Adj]
    (m Δ : ℝ) :
    massivePrecision G m = (m ^ 2 + Δ) • (1 : Matrix V V ℝ) - shiftedHop G Δ := by
  ext u v
  simp [massivePrecision, shiftedHop, add_smul]
  ring

theorem shiftedHop_quadForm_abs_le (G : SimpleGraph V) [DecidableRel G.Adj] {Δ : ℝ}
    (hdeg : ∀ v, (G.degree v : ℝ) ≤ Δ) (x : V → ℝ) :
    |x ⬝ᵥ (shiftedHop G Δ *ᵥ x)| ≤ Δ * (x ⬝ᵥ x) := by
  have hL := graphLaplacian_le_two_deg G hdeg x
  have hM : x ⬝ᵥ (shiftedHop G Δ *ᵥ x) = Δ * (x ⬝ᵥ x) - x ⬝ᵥ (graphLaplacian G *ᵥ x) := by
    simp [shiftedHop, sub_mulVec, dotProduct_sub, smul_mulVec, one_mulVec, dotProduct_smul]
  rw [hM, abs_le]
  constructor <;> linarith

theorem shiftedHop_eigenvalue_abs_le (G : SimpleGraph V) [DecidableRel G.Adj] {Δ : ℝ}
    (hdeg : ∀ v, (G.degree v : ℝ) ≤ Δ) (i : V) :
    |(shiftedHop_isHermitian G Δ).eigenvalues i| ≤ Δ := by
  have hM := shiftedHop_isHermitian G Δ
  let v := hM.eigenvectorBasis i
  have heig := hM.eigenvalues_eq i
  have hnorm : v.ofLp ⬝ᵥ v.ofLp = 1 := by
    have h := hM.eigenvectorBasis.orthonormal.1 i
    rw [EuclideanSpace.norm_eq, Real.sqrt_eq_one] at h
    simpa [dotProduct, sq] using h
  have hle := shiftedHop_quadForm_abs_le G hdeg v.ofLp
  simp only [star_trivial, RCLike.re_to_real] at heig
  rw [heig]
  simpa [hnorm] using hle

theorem shiftedHop_opNorm_le (G : SimpleGraph V) [DecidableRel G.Adj] {Δ : ℝ}
    (hΔ : 0 ≤ Δ) (hdeg : ∀ v, (G.degree v : ℝ) ≤ Δ) :
    ‖shiftedHop G Δ‖ ≤ Δ := by
  have hM := shiftedHop_isHermitian G Δ
  conv_lhs => rw [hM.spectral_theorem, Unitary.conjStarAlgAut_apply, ← Unitary.coe_star]
  rw [CStarRing.norm_mul_coe_unitary, CStarRing.norm_coe_unitary_mul,
    Matrix.l2_opNorm_diagonal]
  rw [pi_norm_le_iff_of_nonneg hΔ]
  intro i
  simpa [RCLike.ofReal_real_eq_id] using shiftedHop_eigenvalue_abs_le G hdeg i

theorem pow_eq_zero_of_lt_edist (G : SimpleGraph V) [DecidableRel G.Adj] (Δ : ℝ) :
    ∀ (k : ℕ) {u v : V}, (k : ℕ∞) < G.edist u v → ((shiftedHop G Δ) ^ k) u v = 0
  | 0, u, v, hk => by
    have hne : u ≠ v := by
      rintro rfl
      simp at hk
    simp [hne]
  | k + 1, u, v, hk => by
    rw [pow_succ, Matrix.mul_apply]
    refine Finset.sum_eq_zero fun w _ => ?_
    by_cases hwv : w = v ∨ G.Adj w v
    · have hed_wv : G.edist w v ≤ 1 := SimpleGraph.edist_le_one_iff_adj_or_eq.mpr hwv.symm
      have hed_tri : G.edist u v ≤ G.edist u w + 1 :=
        calc G.edist u v ≤ G.edist u w + G.edist w v := G.edist_triangle
          _ ≤ G.edist u w + 1 := by gcongr
      have hkw : (k : ℕ∞) < G.edist u w := by
        by_contra hle
        rw [not_lt] at hle
        have h1 : G.edist u w + 1 ≤ (k : ℕ∞) + 1 := by gcongr
        have h2 : G.edist u v ≤ ((k + 1 : ℕ) : ℕ∞) :=
          hed_tri.trans (by simpa [Nat.cast_add] using h1)
        exact not_le_of_gt hk h2
      rw [pow_eq_zero_of_lt_edist G Δ k hkw, zero_mul]
    · push Not at hwv
      rw [shiftedHop_apply_of_ne_not_adj G Δ hwv.1 hwv.2, mul_zero]

theorem pow_eq_zero_of_not_reachable (G : SimpleGraph V) [DecidableRel G.Adj] (Δ : ℝ)
    (k : ℕ) {u v : V} (hnr : ¬ G.Reachable u v) :
    ((shiftedHop G Δ) ^ k) u v = 0 := by
  apply pow_eq_zero_of_lt_edist G Δ k
  rw [SimpleGraph.edist_eq_top_of_not_reachable hnr]
  exact ENat.natCast_lt_top k

theorem shiftedHop_pow_entry_abs_le (G : SimpleGraph V) [DecidableRel G.Adj] {Δ : ℝ}
    (hΔ : 0 ≤ Δ) (hdeg : ∀ v, (G.degree v : ℝ) ≤ Δ) (k : ℕ) (u v : V) :
    |((shiftedHop G Δ) ^ k) u v| ≤ Δ ^ k := by
  have hM := shiftedHop_isHermitian G Δ
  let U : Matrix V V ℝ := hM.eigenvectorUnitary
  let μ : V → ℝ := hM.eigenvalues
  have hspec : shiftedHop G Δ = U * Matrix.diagonal μ * Uᵀ := by
    simpa [U, μ, Unitary.conjStarAlgAut_apply, RCLike.ofReal_real_eq_id, star_eq_conjTranspose,
      conjTranspose_eq_transpose_of_trivial] using hM.spectral_theorem
  have hUTU : Uᵀ * U = 1 := by
    have h := Unitary.coe_star_mul_self hM.eigenvectorUnitary
    simpa [U, star_eq_conjTranspose, conjTranspose_eq_transpose_of_trivial] using h
  have hUUT : U * Uᵀ = 1 := by
    have h := Unitary.coe_mul_star_self hM.eigenvectorUnitary
    simpa [U, star_eq_conjTranspose, conjTranspose_eq_transpose_of_trivial] using h
  have hpow : (shiftedHop G Δ) ^ k = U * Matrix.diagonal (fun i => μ i ^ k) * Uᵀ := by
    induction k with
    | zero => simp [hUUT]
    | succ k ih =>
      rw [pow_succ, ih, hspec]
      calc (U * Matrix.diagonal (fun i => μ i ^ k) * Uᵀ) * (U * Matrix.diagonal μ * Uᵀ)
          = U * Matrix.diagonal (fun i => μ i ^ k) * (Uᵀ * U) * Matrix.diagonal μ * Uᵀ := by
            simp only [Matrix.mul_assoc]
        _ = U * (Matrix.diagonal (fun i => μ i ^ k) * Matrix.diagonal μ) * Uᵀ := by
            simp only [hUTU, Matrix.mul_one, Matrix.mul_assoc]
        _ = U * Matrix.diagonal (fun i => μ i ^ (k + 1)) * Uᵀ := by
            rw [Matrix.diagonal_mul_diagonal]
            simp_rw [← pow_succ]
  have hentry : ((shiftedHop G Δ) ^ k) u v = ∑ i : V, U u i * (μ i ^ k) * U v i := by
    rw [hpow, Matrix.mul_assoc, Matrix.mul_apply]
    refine Finset.sum_congr rfl fun i _ => ?_
    simp [Matrix.diagonal_mul, Matrix.transpose_apply]
    ring
  rw [hentry]
  have hrow_u : ∑ i : V, (U u i) ^ 2 = 1 := by
    have h := congrFun (congrFun hUUT u) u
    simpa [Matrix.mul_apply, Matrix.transpose_apply, sq] using h
  have hrow_v : ∑ i : V, (U v i) ^ 2 = 1 := by
    have h := congrFun (congrFun hUUT v) v
    simpa [Matrix.mul_apply, Matrix.transpose_apply, sq] using h
  calc |∑ i : V, U u i * μ i ^ k * U v i|
      ≤ ∑ i : V, |U u i * μ i ^ k * U v i| := Finset.abs_sum_le_sum_abs _ _
    _ ≤ ∑ i : V, Δ ^ k * (|U u i| * |U v i|) := by
        refine Finset.sum_le_sum fun i _ => ?_
        rw [abs_mul, abs_mul, abs_pow]
        have hμ : |μ i| ^ k ≤ Δ ^ k :=
          pow_le_pow_left₀ (abs_nonneg _) (shiftedHop_eigenvalue_abs_le G hdeg i) k
        calc |U u i| * |μ i| ^ k * |U v i|
            = |μ i| ^ k * (|U u i| * |U v i|) := by ring
          _ ≤ Δ ^ k * (|U u i| * |U v i|) :=
              mul_le_mul_of_nonneg_right hμ (mul_nonneg (abs_nonneg _) (abs_nonneg _))
    _ = Δ ^ k * ∑ i : V, |U u i| * |U v i| := by rw [← Finset.mul_sum]
    _ ≤ Δ ^ k * ∑ i : V, ((U u i) ^ 2 + (U v i) ^ 2) / 2 := by
        refine mul_le_mul_of_nonneg_left (Finset.sum_le_sum fun i _ => ?_) (pow_nonneg hΔ k)
        nlinarith [sq_abs (U u i), sq_abs (U v i), sq_nonneg (|U u i| - |U v i|)]
    _ = Δ ^ k * 1 := by
        congr 1
        rw [← Finset.sum_div, Finset.sum_add_distrib, hrow_u, hrow_v]
        norm_num
    _ = Δ ^ k := mul_one _

end GraphLaplacian

section MatrixFunctions

variable {ι : Type*} [Fintype ι] [DecidableEq ι]

/-- Spectral square root of a real positive-definite matrix. -/
noncomputable def matSqrt {A : Matrix ι ι ℝ} (_hA : A.PosDef) : Matrix ι ι ℝ :=
  cfc Real.sqrt A

/-- Spectral inverse square root of a real positive-definite matrix. -/
noncomputable def matInvSqrt {A : Matrix ι ι ℝ} (_hA : A.PosDef) : Matrix ι ι ℝ :=
  cfc (fun t => (Real.sqrt t)⁻¹) A

/-- Spectral square root of a real positive-semidefinite matrix. -/
noncomputable def matSqrtPSD {A : Matrix ι ι ℝ} (_hA : A.PosSemidef) : Matrix ι ι ℝ :=
  cfc Real.sqrt A

lemma continuousOn_spectrum {A : Matrix ι ι ℝ} (f : ℝ → ℝ) :
    ContinuousOn f (spectrum ℝ A) := by
  rw [continuousOn_iff_continuous_domRestrict]
  fun_prop

lemma lattice_cfc_diagonal_real (f : ℝ → ℝ) (d : ι → ℝ) :
    cfc f (Matrix.diagonal d) = Matrix.diagonal (fun i => f (d i)) := by
  let D : Matrix ι ι ℝ := Matrix.diagonal d
  have hD : D.IsHermitian := Matrix.isHermitian_diagonal_iff.mpr (fun _ => rfl)
  have hd : ∀ i : ι, d i ∈ spectrum ℝ D := by
    intro i
    rw [spectrum.mem_iff]
    intro hu
    have hdiag : algebraMap ℝ (Matrix ι ι ℝ) (d i) - D =
        Matrix.diagonal (fun j => d i - d j) := by
      ext a b
      by_cases hab : a = b <;> simp [D, Algebra.algebraMap_eq_smul_one, hab]
    have hdet : (algebraMap ℝ (Matrix ι ι ℝ) (d i) - D).det = 0 := by
      rw [hdiag, Matrix.det_diagonal]
      exact Finset.prod_eq_zero (Finset.mem_univ i) (sub_self _)
    exact not_isUnit_zero (hdet ▸ (Matrix.isUnit_iff_isUnit_det _).mp hu)
  let φ : C(spectrum ℝ D, ℝ) →⋆ₐ[ℝ] Matrix ι ι ℝ :=
    { toFun := fun g => Matrix.diagonal (fun i => g ⟨d i, hd i⟩)
      map_one' := by ext i j; simp [Matrix.diagonal, Matrix.one_apply]
      map_mul' := fun g₁ g₂ => by rw [Matrix.diagonal_mul_diagonal]; rfl
      map_zero' := by simp [Matrix.diagonal_zero]
      map_add' := fun g₁ g₂ => by rw [Matrix.diagonal_add]; rfl
      commutes' := fun c => by
        ext i j; simp [Algebra.algebraMap_eq_smul_one, Matrix.diagonal, Matrix.one_apply]
      map_star' := fun g => by
        simp [Matrix.star_eq_conjTranspose] }
  have hφ_cont : Continuous φ := by
    refine Continuous.matrix_diagonal (continuous_pi fun i => continuous_eval_const _)
  have hφ_id : φ (.restrict (spectrum ℝ D) (.id ℝ)) = D := by
    ext i j; simp [φ, D]
  have hhom : cfcHom hD.isSelfAdjoint = φ :=
    cfcHom_eq_of_continuous_of_map_id hD.isSelfAdjoint φ hφ_cont hφ_id
  rw [cfc_apply f D hD.isSelfAdjoint (continuousOn_spectrum f), hhom]
  rfl

lemma cfc_conj_unitary (U : Matrix.unitaryGroup ι ℝ) (f : ℝ → ℝ) (d : ι → ℝ) :
    cfc f ((U : Matrix ι ι ℝ) * Matrix.diagonal d * (U : Matrix ι ι ℝ)ᵀ) =
      (U : Matrix ι ι ℝ) * Matrix.diagonal (fun i => f (d i)) * (U : Matrix ι ι ℝ)ᵀ := by
  let D : Matrix ι ι ℝ := Matrix.diagonal d
  have hD : D.IsHermitian := Matrix.isHermitian_diagonal_iff.mpr (fun _ => rfl)
  let φ : Matrix ι ι ℝ →⋆ₐ[ℝ] Matrix ι ι ℝ :=
    (Unitary.conjStarAlgAut ℝ (Matrix ι ι ℝ) U).toStarAlgHom
  have hφ_cont : Continuous φ := by
    change Continuous (fun A : Matrix ι ι ℝ => (U : Matrix ι ι ℝ) * A * star (U : Matrix ι ι ℝ))
    fun_prop
  have hUD : IsSelfAdjoint (φ D) := by
    rw [IsSelfAdjoint, ← map_star, hD.isSelfAdjoint.star_eq]
  have hmap := φ.map_cfc f D (continuousOn_spectrum f) hφ_cont hD.isSelfAdjoint hUD
  have hφ_eq : φ D = (U : Matrix ι ι ℝ) * D * (U : Matrix ι ι ℝ)ᵀ := by
    simp [φ, Unitary.conjStarAlgAut_apply, star_eq_conjTranspose, conjTranspose_eq_transpose_of_trivial]
  have hφ_cfc : φ (cfc f D) = (U : Matrix ι ι ℝ) * cfc f D * (U : Matrix ι ι ℝ)ᵀ := by
    simp [φ, Unitary.conjStarAlgAut_apply, star_eq_conjTranspose, conjTranspose_eq_transpose_of_trivial]
  rw [hφ_eq] at hmap
  rw [← hmap, hφ_cfc, lattice_cfc_diagonal_real]

lemma cfc_isHermitian {A : Matrix ι ι ℝ} (f : ℝ → ℝ) :
    (cfc f A).IsHermitian := by
  rw [Matrix.isHermitian_iff_isSelfAdjoint]
  exact cfc_predicate f A

lemma cfc_posDef {A : Matrix ι ι ℝ} (hA : A.PosDef) {f : ℝ → ℝ}
    (hf : ∀ x ∈ spectrum ℝ A, 0 < f x) : (cfc f A).PosDef := by
  rw [hA.isHermitian.cfc_eq, Matrix.IsHermitian.cfc, Unitary.conjStarAlgAut_apply]
  refine Unitary.isUnit_coe.posDef_star_right_conjugate_iff.mpr ?_
  rw [Matrix.posDef_diagonal_iff]
  intro i
  exact hf (hA.isHermitian.eigenvalues i) (hA.isHermitian.eigenvalues_mem_spectrum_real i)

lemma cfc_posSemidef {A : Matrix ι ι ℝ} (hA : A.PosSemidef) {f : ℝ → ℝ}
    (hf : ∀ x ∈ spectrum ℝ A, 0 ≤ f x) : (cfc f A).PosSemidef := by
  rw [hA.isHermitian.cfc_eq, Matrix.IsHermitian.cfc, Unitary.conjStarAlgAut_apply]
  refine Unitary.isUnit_coe.posSemidef_star_right_conjugate_iff.mpr ?_
  rw [Matrix.posSemidef_diagonal_iff]
  intro i
  exact hf (hA.isHermitian.eigenvalues i) (hA.isHermitian.eigenvalues_mem_spectrum_real i)

theorem matSqrt_isHermitian {A : Matrix ι ι ℝ} (hA : A.PosDef) :
    (matSqrt hA).IsHermitian :=
  cfc_isHermitian Real.sqrt

theorem matSqrt_isSymm {A : Matrix ι ι ℝ} (hA : A.PosDef) :
    (matSqrt hA).IsSymm :=
  matSqrt_isHermitian hA

theorem matInvSqrt_isHermitian {A : Matrix ι ι ℝ} (hA : A.PosDef) :
    (matInvSqrt hA).IsHermitian :=
  cfc_isHermitian (fun t => (Real.sqrt t)⁻¹)

theorem matInvSqrt_isSymm {A : Matrix ι ι ℝ} (hA : A.PosDef) :
    (matInvSqrt hA).IsSymm :=
  matInvSqrt_isHermitian hA

theorem matSqrtPSD_isHermitian {A : Matrix ι ι ℝ} (hA : A.PosSemidef) :
    (matSqrtPSD hA).IsHermitian :=
  cfc_isHermitian Real.sqrt

theorem matSqrtPSD_isSymm {A : Matrix ι ι ℝ} (hA : A.PosSemidef) :
    (matSqrtPSD hA).IsSymm :=
  matSqrtPSD_isHermitian hA

theorem matSqrt_posDef {A : Matrix ι ι ℝ} (hA : A.PosDef) :
    (matSqrt hA).PosDef := by
  refine cfc_posDef hA fun x hx => ?_
  rw [hA.isHermitian.spectrum_real_eq_range_eigenvalues] at hx
  obtain ⟨i, rfl⟩ := hx
  exact Real.sqrt_pos.mpr (hA.eigenvalues_pos i)

theorem matInvSqrt_posDef {A : Matrix ι ι ℝ} (hA : A.PosDef) :
    (matInvSqrt hA).PosDef := by
  refine cfc_posDef hA fun x hx => ?_
  rw [hA.isHermitian.spectrum_real_eq_range_eigenvalues] at hx
  obtain ⟨i, rfl⟩ := hx
  exact inv_pos.mpr (Real.sqrt_pos.mpr (hA.eigenvalues_pos i))

theorem matSqrtPSD_mul_self {A : Matrix ι ι ℝ} (hA : A.PosSemidef) :
    matSqrtPSD hA * matSqrtPSD hA = A := by
  unfold matSqrtPSD
  rw [← cfc_mul Real.sqrt Real.sqrt A (continuousOn_spectrum _) (continuousOn_spectrum _)]
  have heq : Set.EqOn (fun x : ℝ => Real.sqrt x * Real.sqrt x) id (spectrum ℝ A) := by
    intro x hx
    rw [hA.isHermitian.spectrum_real_eq_range_eigenvalues] at hx
    obtain ⟨i, rfl⟩ := hx
    exact Real.mul_self_sqrt (hA.eigenvalues_nonneg i)
  rw [cfc_congr heq, cfc_id ℝ A (ha := hA.isHermitian.isSelfAdjoint)]

theorem matSqrt_mul_self {A : Matrix ι ι ℝ} (hA : A.PosDef) :
    matSqrt hA * matSqrt hA = A :=
  matSqrtPSD_mul_self hA.posSemidef

theorem matInvSqrt_mul_matSqrt {A : Matrix ι ι ℝ} (hA : A.PosDef) :
    matInvSqrt hA * matSqrt hA = 1 := by
  unfold matInvSqrt matSqrt
  rw [← cfc_mul (fun t => (Real.sqrt t)⁻¹) Real.sqrt A (continuousOn_spectrum _)
    (continuousOn_spectrum _)]
  have heq : Set.EqOn (fun x : ℝ => (Real.sqrt x)⁻¹ * Real.sqrt x) (fun _ => 1) (spectrum ℝ A) := by
    intro x hx
    rw [hA.isHermitian.spectrum_real_eq_range_eigenvalues] at hx
    obtain ⟨i, rfl⟩ := hx
    exact inv_mul_cancel₀ (Real.sqrt_pos.mpr (hA.eigenvalues_pos i)).ne'
  rw [cfc_congr heq, cfc_const_one ℝ A (ha := hA.isHermitian.isSelfAdjoint)]

theorem matSqrt_mul_matInvSqrt {A : Matrix ι ι ℝ} (hA : A.PosDef) :
    matSqrt hA * matInvSqrt hA = 1 := by
  unfold matSqrt matInvSqrt
  rw [← cfc_mul Real.sqrt (fun t => (Real.sqrt t)⁻¹) A (continuousOn_spectrum _)
    (continuousOn_spectrum _)]
  have heq : Set.EqOn (fun x : ℝ => Real.sqrt x * (Real.sqrt x)⁻¹) (fun _ => 1) (spectrum ℝ A) := by
    intro x hx
    rw [hA.isHermitian.spectrum_real_eq_range_eigenvalues] at hx
    obtain ⟨i, rfl⟩ := hx
    exact mul_inv_cancel₀ (Real.sqrt_pos.mpr (hA.eigenvalues_pos i)).ne'
  rw [cfc_congr heq, cfc_const_one ℝ A (ha := hA.isHermitian.isSelfAdjoint)]

theorem matInvSqrt_mul_self {A : Matrix ι ι ℝ} (hA : A.PosDef) :
    matInvSqrt hA * matInvSqrt hA = A⁻¹ := by
  refine Matrix.inv_eq_right_inv ?_ |>.symm
  calc A * (matInvSqrt hA * matInvSqrt hA)
      = (matSqrt hA * matSqrt hA) * (matInvSqrt hA * matInvSqrt hA) := by rw [matSqrt_mul_self hA]
    _ = matSqrt hA * (matSqrt hA * matInvSqrt hA) * matInvSqrt hA := by simp only [Matrix.mul_assoc]
    _ = matSqrt hA * matInvSqrt hA := by
        conv_lhs => rw [matSqrt_mul_matInvSqrt hA, Matrix.mul_one]
    _ = 1 := matSqrt_mul_matInvSqrt hA

theorem inv_eq_cfc {A : Matrix ι ι ℝ} (hA : A.PosDef) :
    A⁻¹ = cfc (fun t : ℝ => t⁻¹) A := by
  refine Matrix.inv_eq_right_inv ?_
  calc A * cfc (fun t : ℝ => t⁻¹) A
      = cfc id A * cfc (fun t : ℝ => t⁻¹) A := by
        rw [cfc_id ℝ A (ha := hA.isHermitian.isSelfAdjoint)]
    _ = cfc (fun x : ℝ => id x * x⁻¹) A := by
        rw [← cfc_mul id (fun t : ℝ => t⁻¹) A (continuousOn_spectrum _) (continuousOn_spectrum _)]
    _ = cfc (fun _ : ℝ => (1 : ℝ)) A := by
        refine cfc_congr fun x hx => ?_
        rw [hA.isHermitian.spectrum_real_eq_range_eigenvalues] at hx
        obtain ⟨i, rfl⟩ := hx
        exact mul_inv_cancel₀ (hA.eigenvalues_pos i).ne'
    _ = 1 := cfc_const_one ℝ A (ha := hA.isHermitian.isSelfAdjoint)

end MatrixFunctions

section ExponentialDecay

variable {V : Type*} [Fintype V] [DecidableEq V]

lemma cfc_massivePrecision_entry_hasSum (G : SimpleGraph V) [DecidableRel G.Adj]
    {Δ m : ℝ} (hΔ : 0 < Δ) (hm : 0 < m) (hdeg : ∀ v, (G.degree v : ℝ) ≤ Δ)
    (f : ℝ → ℝ) (coeff : ℕ → ℝ)
    (hseries : ∀ t : ℝ, |t| ≤ Δ / (m ^ 2 + Δ) →
      HasSum (fun k : ℕ => coeff k * t ^ k) (f ((m ^ 2 + Δ) * (1 - t))))
    (u v : V) :
    HasSum (fun k : ℕ => coeff k * (m ^ 2 + Δ)⁻¹ ^ k * ((shiftedHop G Δ ^ k) u v))
      ((cfc f (massivePrecision G m)) u v) := by
  let α : ℝ := m ^ 2 + Δ
  have hα : 0 < α := by positivity
  let hM := shiftedHop_isHermitian G Δ
  let U : Matrix V V ℝ := hM.eigenvectorUnitary
  let μ : V → ℝ := hM.eigenvalues
  have hspec : shiftedHop G Δ = U * Matrix.diagonal μ * Uᵀ := by
    simpa [U, μ, Unitary.conjStarAlgAut_apply, RCLike.ofReal_real_eq_id, star_eq_conjTranspose,
      conjTranspose_eq_transpose_of_trivial] using hM.spectral_theorem
  have hUTU : Uᵀ * U = 1 := by
    have h := Unitary.coe_star_mul_self hM.eigenvectorUnitary
    simpa [U, star_eq_conjTranspose, conjTranspose_eq_transpose_of_trivial] using h
  have hUUT : U * Uᵀ = 1 := by
    have h := Unitary.coe_mul_star_self hM.eigenvectorUnitary
    simpa [U, star_eq_conjTranspose, conjTranspose_eq_transpose_of_trivial] using h
  have hpow : ∀ k : ℕ, (shiftedHop G Δ) ^ k = U * Matrix.diagonal (fun i => μ i ^ k) * Uᵀ := by
    intro k
    induction k with
    | zero => simp [hUUT]
    | succ k ih =>
      rw [pow_succ, ih, hspec]
      calc (U * Matrix.diagonal (fun i => μ i ^ k) * Uᵀ) * (U * Matrix.diagonal μ * Uᵀ)
          = U * Matrix.diagonal (fun i => μ i ^ k) * (Uᵀ * U) * Matrix.diagonal μ * Uᵀ := by
            simp only [Matrix.mul_assoc]
        _ = U * (Matrix.diagonal (fun i => μ i ^ k) * Matrix.diagonal μ) * Uᵀ := by
            simp only [hUTU, Matrix.mul_one, Matrix.mul_assoc]
        _ = U * Matrix.diagonal (fun i => μ i ^ (k + 1)) * Uᵀ := by
            rw [Matrix.diagonal_mul_diagonal]
            simp_rw [← pow_succ]
  have hA_eq : massivePrecision G m = U * Matrix.diagonal (fun i => α - μ i) * Uᵀ := by
    rw [massivePrecision_eq_sub_shiftedHop G m Δ, hspec]
    have h1 : α • (1 : Matrix V V ℝ) = U * Matrix.diagonal (fun _ => α) * Uᵀ := by
      calc α • (1 : Matrix V V ℝ)
          = α • (U * Uᵀ) := by rw [hUUT]
        _ = U * (α • 1) * Uᵀ := by simp
        _ = U * Matrix.diagonal (fun _ => α) * Uᵀ := by
            congr 2; ext i j; by_cases hij : i = j <;> simp [hij]
    rw [h1, ← Matrix.sub_mul, ← Matrix.mul_sub]
    congr 2
    ext i j
    by_cases hij : i = j <;> simp [hij]
  have hcfc : cfc f (massivePrecision G m) = U * Matrix.diagonal (fun i => f (α - μ i)) * Uᵀ := by
    rw [hA_eq]
    exact cfc_conj_unitary hM.eigenvectorUnitary f (fun i => α - μ i)
  have hentry_cfc : (cfc f (massivePrecision G m)) u v =
      ∑ i : V, U u i * f (α - μ i) * U v i := by
    rw [hcfc, Matrix.mul_assoc, Matrix.mul_apply]
    refine Finset.sum_congr rfl fun i _ => ?_
    simp [Matrix.diagonal_mul, Matrix.transpose_apply]
    ring
  have hentry_pow : ∀ k : ℕ, ((shiftedHop G Δ) ^ k) u v = ∑ i : V, U u i * μ i ^ k * U v i := by
    intro k
    rw [hpow k, Matrix.mul_assoc, Matrix.mul_apply]
    refine Finset.sum_congr rfl fun i _ => ?_
    simp [Matrix.diagonal_mul, Matrix.transpose_apply]
    ring
  have hterm : ∀ i ∈ (Finset.univ : Finset V),
      HasSum (fun k : ℕ => coeff k * α⁻¹ ^ k * (U u i * μ i ^ k * U v i))
        (U u i * f (α - μ i) * U v i) := by
    intro i _
    have ht : |μ i / α| ≤ Δ / α := by
      rw [abs_div, abs_of_pos hα]
      exact div_le_div_of_nonneg_right (shiftedHop_eigenvalue_abs_le G hdeg i) hα.le
    have hsi := hseries (μ i / α) ht
    have hα_sub : α * (1 - μ i / α) = α - μ i := by
      field_simp [hα.ne']
    rw [hα_sub] at hsi
    have hsm := (hsi.mul_left (U u i)).mul_right (U v i)
    refine hsm.congr_fun fun k => ?_
    rw [div_pow, inv_eq_one_div, div_pow, one_pow]
    ring
  have hsum := hasSum_sum hterm
  rw [← hentry_cfc] at hsum
  refine hsum.congr_fun fun k => ?_
  rw [hentry_pow k, Finset.mul_sum]

lemma cfc_massivePrecision_entry_eq_zero_of_not_reachable (G : SimpleGraph V) [DecidableRel G.Adj]
    {Δ m : ℝ} (hΔ : 0 < Δ) (hm : 0 < m) (hdeg : ∀ v, (G.degree v : ℝ) ≤ Δ)
    (f : ℝ → ℝ) (coeff : ℕ → ℝ)
    (hseries : ∀ t : ℝ, |t| ≤ Δ / (m ^ 2 + Δ) →
      HasSum (fun k : ℕ => coeff k * t ^ k) (f ((m ^ 2 + Δ) * (1 - t))))
    {u v : V} (hnr : ¬ G.Reachable u v) :
    (cfc f (massivePrecision G m)) u v = 0 := by
  have hs := cfc_massivePrecision_entry_hasSum G hΔ hm hdeg f coeff hseries u v
  have hzero : (fun k : ℕ => coeff k * (m ^ 2 + Δ)⁻¹ ^ k * ((shiftedHop G Δ ^ k) u v)) = 0 := by
    ext k
    simp [pow_eq_zero_of_not_reachable G Δ k hnr]
  rw [hzero] at hs
  exact hs.unique hasSum_zero

lemma series_tail_bound_of_eq_zero_lt (d : ℕ) (α Δ : ℝ) (hα : 0 < α) (_hΔ : 0 ≤ Δ)
    (coeff B entry : ℕ → ℝ) (target : ℝ)
    (hs : HasSum (fun k : ℕ => coeff k * α⁻¹ ^ k * entry k) target)
    (hlt : ∀ k < d, entry k = 0)
    (hcoeff : ∀ k : ℕ, |coeff k| ≤ B k)
    (hentry : ∀ k : ℕ, |entry k| ≤ Δ ^ k)
    (hB_sum : Summable (fun k : ℕ => B k * (Δ / α) ^ k)) :
    |target| ≤ ∑' n : ℕ, B (d + n) * (Δ / α) ^ (d + n) := by
  let ρ : ℝ := Δ / α
  let term : ℕ → ℝ := fun k => coeff k * α⁻¹ ^ k * entry k
  have hlt_range : ∀ k ∈ Finset.range d, term k = 0 := by
    intro k hk
    simp [term, hlt k (Finset.mem_range.mp hk)]
  have hs_shift : HasSum (fun n : ℕ => term (n + d)) target := by
    have h := (hasSum_nat_add_iff' d).mpr hs
    rwa [Finset.sum_eq_zero hlt_range, sub_zero] at h
  have hmaj_sum : Summable (fun n : ℕ => B (n + d) * ρ ^ (n + d)) :=
    (summable_nat_add_iff d).mpr hB_sum
  have hle_term : ∀ n : ℕ, ‖term (n + d)‖ ≤ B (n + d) * ρ ^ (n + d) := by
    intro n
    dsimp only [term]
    rw [Real.norm_eq_abs, abs_mul, abs_mul, abs_pow, abs_of_pos (inv_pos.mpr hα)]
    have h1 : |coeff (n + d)| ≤ B (n + d) := hcoeff (n + d)
    have h2 : |entry (n + d)| ≤ Δ ^ (n + d) := hentry (n + d)
    have h12 : |coeff (n + d)| * α⁻¹ ^ (n + d) ≤ B (n + d) * α⁻¹ ^ (n + d) :=
      mul_le_mul_of_nonneg_right h1 (pow_nonneg (inv_pos.mpr hα).le _)
    have h123 : (|coeff (n + d)| * α⁻¹ ^ (n + d)) * |entry (n + d)| ≤
        (B (n + d) * α⁻¹ ^ (n + d)) * Δ ^ (n + d) :=
      mul_le_mul h12 h2 (abs_nonneg _)
        (mul_nonneg ((abs_nonneg _).trans h1) (pow_nonneg (inv_pos.mpr hα).le _))
    refine h123.trans_eq ?_
    have hpow_div : (α⁻¹ : ℝ) ^ (n + d) * Δ ^ (n + d) = ρ ^ (n + d) := by
      simp only [ρ, div_eq_inv_mul, mul_pow]
    rw [mul_assoc, hpow_div]
  have hs_norm : Summable (fun n : ℕ => ‖term (n + d)‖) :=
    Summable.of_nonneg_of_le (fun _ => norm_nonneg _) hle_term hmaj_sum
  have htsum_bound : |target| ≤ ∑' n : ℕ, B (n + d) * ρ ^ (n + d) :=
    calc |target|
        = ‖target‖ := (Real.norm_eq_abs _).symm
      _ = ‖∑' n : ℕ, term (n + d)‖ := by rw [hs_shift.tsum_eq]
      _ ≤ ∑' n : ℕ, ‖term (n + d)‖ := norm_tsum_le_tsum_norm hs_norm
      _ ≤ ∑' n : ℕ, B (n + d) * ρ ^ (n + d) := hs_norm.tsum_le_tsum hle_term hmaj_sum
  refine htsum_bound.trans_eq ?_
  congr 1; ext n; rw [Nat.add_comm]

lemma cfc_massivePrecision_entry_bound (G : SimpleGraph V) [DecidableRel G.Adj]
    {Δ m : ℝ} (hΔ : 0 < Δ) (hm : 0 < m) (hdeg : ∀ v, (G.degree v : ℝ) ≤ Δ)
    (f : ℝ → ℝ) (coeff B : ℕ → ℝ)
    (hseries : ∀ t : ℝ, |t| ≤ Δ / (m ^ 2 + Δ) →
      HasSum (fun k : ℕ => coeff k * t ^ k) (f ((m ^ 2 + Δ) * (1 - t))))
    (hB : ∀ k : ℕ, |coeff k| ≤ B k)
    (hB_sum : Summable (fun k : ℕ => B k * (Δ / (m ^ 2 + Δ)) ^ k))
    {u v : V} (hreach : G.Reachable u v) :
    |(cfc f (massivePrecision G m)) u v| ≤
      ∑' n : ℕ, B (G.dist u v + n) * (Δ / (m ^ 2 + Δ)) ^ (G.dist u v + n) := by
  refine series_tail_bound_of_eq_zero_lt (G.dist u v) (m ^ 2 + Δ) Δ (by positivity) hΔ.le
    coeff B (fun k => ((shiftedHop G Δ ^ k) u v)) ((cfc f (massivePrecision G m)) u v)
    (cfc_massivePrecision_entry_hasSum G hΔ hm hdeg f coeff hseries u v)
    (fun k hk => ?_) hB (fun k => shiftedHop_pow_entry_abs_le G hΔ.le hdeg k u v) hB_sum
  have hke : (k : ℕ∞) < G.edist u v := by
    rw [← hreach.coe_dist_eq_edist]
    exact Nat.cast_lt.mpr hk
  exact pow_eq_zero_of_lt_edist G Δ k hke

theorem lattice_resolvent_exp_decay (G : SimpleGraph V) [DecidableRel G.Adj]
    {Δ m : ℝ} (hΔ : 0 < Δ) (hm : 0 < m) (hdeg : ∀ v, (G.degree v : ℝ) ≤ Δ)
    {u v : V} (hreach : G.Reachable u v) :
    |(massivePrecision G m)⁻¹ u v| ≤ (1 / m ^ 2) * (Δ / (m ^ 2 + Δ)) ^ (G.dist u v) := by
  let α : ℝ := m ^ 2 + Δ
  let ρ : ℝ := Δ / α
  have hα : 0 < α := by positivity
  have hρ_nonneg : 0 ≤ ρ := by positivity
  have hρ_lt : ρ < 1 := by
    rw [div_lt_one hα]
    linarith [sq_pos_of_pos hm]
  have hseries : ∀ t : ℝ, |t| ≤ ρ →
      HasSum (fun k : ℕ => α⁻¹ * t ^ k) ((α * (1 - t))⁻¹) := by
    intro t ht
    have ht_lt : ‖t‖ < 1 := by
      rw [Real.norm_eq_abs]
      exact lt_of_le_of_lt ht hρ_lt
    have hgeom : HasSum (fun k : ℕ => t ^ k) (1 - t)⁻¹ :=
      hasSum_geometric_of_norm_lt_one ht_lt
    rw [_root_.mul_inv_rev, mul_comm (1 - t)⁻¹ α⁻¹]
    exact hgeom.mul_left α⁻¹
  have hB_sum : Summable (fun k : ℕ => α⁻¹ * ρ ^ k) :=
    (summable_geometric_of_lt_one hρ_nonneg hρ_lt).mul_left α⁻¹
  rw [inv_eq_cfc (massivePrecision_posDef G hm)]
  have hbd := cfc_massivePrecision_entry_bound G hΔ hm hdeg
    (fun t => t⁻¹) (fun _ => α⁻¹) (fun _ => α⁻¹) hseries
    (fun _ => le_of_eq (abs_of_pos (inv_pos.mpr hα))) hB_sum hreach
  refine hbd.trans_eq ?_
  have hgeom_sum : ∑' n : ℕ, α⁻¹ * ρ ^ (G.dist u v + n) = α⁻¹ * ρ ^ G.dist u v * (1 - ρ)⁻¹ := by
    have hpow : (fun n : ℕ => α⁻¹ * ρ ^ (G.dist u v + n)) =
        fun n : ℕ => (α⁻¹ * ρ ^ G.dist u v) * ρ ^ n := by
      ext n; rw [pow_add]; ring
    rw [hpow, tsum_mul_left, tsum_geometric_of_lt_one hρ_nonneg hρ_lt]
  change ∑' n : ℕ, α⁻¹ * ρ ^ (G.dist u v + n) = (1 / m ^ 2) * ρ ^ G.dist u v
  rw [hgeom_sum]
  have h1mρ : 1 - ρ = m ^ 2 / α := by
    simp only [ρ, α]
    field_simp [hα.ne']
    ring
  rw [h1mρ, inv_div]
  have hα_ne : α ≠ 0 := hα.ne'
  have hm2_ne : m ^ 2 ≠ 0 := (sq_pos_of_pos hm).ne'
  field_simp [hα_ne, hm2_ne]

lemma invSqrtCoeff_recurrence (k : ℕ) :
    Ring.choose ((1 / 2 : ℝ) + (k + 1 : ℕ) - 1) (k + 1) =
      Ring.choose ((1 / 2 : ℝ) + k - 1) k * (((k : ℝ) + 1 / 2) / ((k : ℝ) + 1)) := by
  have h := Ring.choose_add_smul_choose ((1 / 2 : ℝ) + k - 1) k 1
  simp only [Nat.choose_one_right, nsmul_eq_mul, Nat.cast_add, Nat.cast_one] at h
  have h1 : (1 / 2 : ℝ) + k - 1 + 1 = (k : ℝ) + 1 / 2 := by ring
  have h2 : Ring.choose ((k : ℝ) + 1 / 2) 1 = (k : ℝ) + 1 / 2 := Ring.choose_one_right _
  rw [h1, h2] at h
  have hk1 : (k : ℝ) + 1 ≠ 0 := by positivity
  have h_eq : ((1 / 2 : ℝ) + (k + 1 : ℕ) - 1) = (k : ℝ) + 1 / 2 := by
    push_cast; ring
  rw [h_eq]
  calc Ring.choose ((k : ℝ) + 1 / 2) (k + 1)
      = ((k : ℝ) + 1) * Ring.choose ((k : ℝ) + 1 / 2) (k + 1) / ((k : ℝ) + 1) := by
        field_simp [hk1]
    _ = ((k : ℝ) + 1 / 2) * Ring.choose ((1 / 2 : ℝ) + k - 1) k / ((k : ℝ) + 1) := by
        rw [h]
    _ = Ring.choose ((1 / 2 : ℝ) + k - 1) k * (((k : ℝ) + 1 / 2) / ((k : ℝ) + 1)) := by ring

lemma invSqrtCoeff_pos (k : ℕ) :
    0 < Ring.choose ((1 / 2 : ℝ) + k - 1) k := by
  induction k with
  | zero => simp
  | succ k ih =>
    rw [invSqrtCoeff_recurrence]
    positivity

lemma invSqrtCoeff_antitone :
    Antitone (fun k : ℕ => Ring.choose ((1 / 2 : ℝ) + k - 1) k) := by
  refine antitone_nat_of_succ_le fun k => ?_
  rw [invSqrtCoeff_recurrence]
  have hle : ((k : ℝ) + 1 / 2) / ((k : ℝ) + 1) ≤ 1 := by
    rw [div_le_one (by positivity)]
    linarith
  exact mul_le_of_le_one_right (invSqrtCoeff_pos k).le hle

theorem lattice_invSqrt_exp_decay (G : SimpleGraph V) [DecidableRel G.Adj]
    {Δ m : ℝ} (hΔ : 0 < Δ) (hm : 0 < m) (hdeg : ∀ v, (G.degree v : ℝ) ≤ Δ)
    {u v : V} (hreach : G.Reachable u v) :
    |(matInvSqrt (massivePrecision_posDef G hm)) u v| ≤
      (1 / m) * (Δ / (m ^ 2 + Δ)) ^ (G.dist u v) := by
  let α : ℝ := m ^ 2 + Δ
  let ρ : ℝ := Δ / α
  let c : ℕ → ℝ := fun k => Ring.choose ((1 / 2 : ℝ) + k - 1) k
  have hα : 0 < α := by positivity
  have hρ_nonneg : 0 ≤ ρ := by positivity
  have hρ_lt : ρ < 1 := by
    rw [div_lt_one hα]
    linarith [sq_pos_of_pos hm]
  have hbinom : ∀ t : ℝ, |t| ≤ ρ → HasSum (fun k : ℕ => c k * t ^ k) ((Real.sqrt (1 - t))⁻¹) := by
    intro t ht
    have ht_ball : t ∈ Metric.eball (0 : ℝ) 1 := by
      rw [← ENNReal.ofReal_one, Metric.eball_ofReal, Metric.mem_ball, Real.dist_eq, sub_zero]
      exact lt_of_le_of_lt ht hρ_lt
    have hs := (Real.one_div_one_sub_rpow_hasFPowerSeriesOnBall_zero (1 / 2 : ℝ)).hasSum ht_ball
    have hval : 1 / (1 - (0 + t)) ^ (1 / 2 : ℝ) = (Real.sqrt (1 - t))⁻¹ := by
      rw [zero_add, one_div, Real.sqrt_eq_rpow]
    rw [hval] at hs
    refine hs.congr_fun fun k => ?_
    simp [c, FormalMultilinearSeries.ofScalars, mul_comm]
  have hseries : ∀ t : ℝ, |t| ≤ ρ →
      HasSum (fun k : ℕ => ((Real.sqrt α)⁻¹ * c k) * t ^ k) ((Real.sqrt (α * (1 - t)))⁻¹) := by
    intro t ht
    have hmul : (Real.sqrt α)⁻¹ * (Real.sqrt (1 - t))⁻¹ = (Real.sqrt (α * (1 - t)))⁻¹ := by
      rw [← mul_inv, Real.sqrt_mul hα.le]
    rw [← hmul]
    simpa [mul_assoc] using (hbinom t ht).mul_left (Real.sqrt α)⁻¹
  have hB_sum : Summable (fun k : ℕ => ((Real.sqrt α)⁻¹ * c k) * ρ ^ k) :=
    (hseries ρ (by rw [abs_of_nonneg hρ_nonneg])).summable
  unfold matInvSqrt
  have hbd := cfc_massivePrecision_entry_bound G hΔ hm hdeg
    (fun t => (Real.sqrt t)⁻¹)
    (fun k => (Real.sqrt α)⁻¹ * c k)
    (fun k => (Real.sqrt α)⁻¹ * c k)
    hseries
    (fun k => le_of_eq (abs_of_pos (mul_pos (inv_pos.mpr (Real.sqrt_pos.mpr hα)) (invSqrtCoeff_pos k))))
    hB_sum hreach
  refine hbd.trans ?_
  have hterm_le : ∀ n : ℕ,
      ((Real.sqrt α)⁻¹ * c (n + G.dist u v)) * ρ ^ (n + G.dist u v) ≤
        ρ ^ G.dist u v * (((Real.sqrt α)⁻¹ * c n) * ρ ^ n) := by
    intro n
    have hc_le : c (n + G.dist u v) ≤ c n := invSqrtCoeff_antitone (Nat.le_add_right n (G.dist u v))
    rw [pow_add]
    have h1 : (Real.sqrt α)⁻¹ * c (n + G.dist u v) ≤ (Real.sqrt α)⁻¹ * c n :=
      mul_le_mul_of_nonneg_left hc_le (inv_nonneg.mpr (Real.sqrt_nonneg _))
    calc (Real.sqrt α)⁻¹ * c (n + G.dist u v) * (ρ ^ n * ρ ^ G.dist u v)
        ≤ (Real.sqrt α)⁻¹ * c n * (ρ ^ n * ρ ^ G.dist u v) :=
          mul_le_mul_of_nonneg_right h1 (mul_nonneg (pow_nonneg hρ_nonneg _) (pow_nonneg hρ_nonneg _))
      _ = ρ ^ G.dist u v * ((Real.sqrt α)⁻¹ * c n * ρ ^ n) := by ring
  have hsum_maj : Summable (fun n : ℕ => ρ ^ G.dist u v * (((Real.sqrt α)⁻¹ * c n) * ρ ^ n)) :=
    hB_sum.mul_left _
  have htsum_eq_shift :
      (∑' n : ℕ, ((Real.sqrt α)⁻¹ * c (G.dist u v + n)) * ρ ^ (G.dist u v + n)) =
        ∑' n : ℕ, ((Real.sqrt α)⁻¹ * c (n + G.dist u v)) * ρ ^ (n + G.dist u v) := by
    congr 1; ext n; rw [Nat.add_comm]
  rw [htsum_eq_shift]
  have hsum_le := ((summable_nat_add_iff (G.dist u v)).mpr hB_sum).tsum_le_tsum hterm_le hsum_maj
  refine hsum_le.trans_eq ?_
  rw [tsum_mul_left, (hseries ρ (by rw [abs_of_nonneg hρ_nonneg])).tsum_eq]
  have h1mρ : α * (1 - ρ) = m ^ 2 := by
    simp only [ρ, α]
    field_simp [hα.ne']
    ring
  rw [h1mρ, Real.sqrt_sq hm.le, one_div, mul_comm]

lemma sqrtCoeff_recurrence (k : ℕ) :
    Ring.choose (1 / 2 : ℝ) (k + 1) =
      Ring.choose (1 / 2 : ℝ) k * ((1 / 2 : ℝ) - k) / ((k : ℝ) + 1) := by
  rw [Ring.choose_eq_smul, Ring.choose_eq_smul, descPochhammer_succ_right,
    Polynomial.smeval_mul, Polynomial.smeval_sub, Polynomial.smeval_X, Polynomial.smeval_natCast,
    pow_one, pow_zero, nsmul_one, smul_eq_mul, smul_eq_mul, Nat.factorial_succ, Nat.cast_mul,
    Nat.cast_add, Nat.cast_one]
  have hfac : (k.factorial : ℝ) ≠ 0 := Nat.cast_ne_zero.mpr (Nat.factorial_ne_zero k)
  have hk1 : (k : ℝ) + 1 ≠ 0 := by positivity
  field_simp [hfac, hk1]

lemma sqrtCoeff_neg_of_pos : ∀ {k : ℕ}, 0 < k → (-1 : ℝ) ^ k * Ring.choose (1 / 2 : ℝ) k < 0
  | 0, hk => by omega
  | 1, _ => by
    rw [pow_one, Ring.choose_one_right]
    norm_num
  | k + 2, _ => by
    have ih := sqrtCoeff_neg_of_pos (Nat.succ_pos k)
    rw [pow_succ _ (k + 1), sqrtCoeff_recurrence (k + 1)]
    have hnum : (0 : ℝ) < ↑(k + 1) - 1 / 2 := by push_cast; linarith
    have hfac : (0 : ℝ) < (↑(k + 1) - 1 / 2) / (↑(k + 1) + 1) :=
      div_pos hnum (by positivity)
    have heq : (-1 : ℝ) ^ (k + 1) * (-1) *
        (Ring.choose (1 / 2 : ℝ) (k + 1) * (1 / 2 - ↑(k + 1)) / (↑(k + 1) + 1)) =
        ((-1 : ℝ) ^ (k + 1) * Ring.choose (1 / 2 : ℝ) (k + 1)) *
          ((↑(k + 1) - 1 / 2) / (↑(k + 1) + 1)) := by
      push_cast; ring
    rw [heq]
    exact mul_neg_of_neg_of_pos ih hfac

lemma abs_sqrtCoeff_antitone :
    Antitone (fun k : ℕ => |(-1 : ℝ) ^ k * Ring.choose (1 / 2 : ℝ) k|) := by
  refine antitone_nat_of_succ_le fun k => ?_
  rcases k with _ | k
  · simp
    norm_num
  · rw [pow_succ _ (k + 1), sqrtCoeff_recurrence (k + 1)]
    have heq : (-1 : ℝ) ^ (k + 1) * (-1) *
        (Ring.choose (1 / 2 : ℝ) (k + 1) * (1 / 2 - ↑(k + 1)) / (↑(k + 1) + 1)) =
        ((-1 : ℝ) ^ (k + 1) * Ring.choose (1 / 2 : ℝ) (k + 1)) *
          (((↑(k + 1) : ℝ) - 1 / 2) / ((↑(k + 1) : ℝ) + 1)) := by
      push_cast; ring
    have hnum : (0 : ℝ) < (↑(k + 1) : ℝ) - 1 / 2 := by push_cast; linarith
    have hfac_pos : (0 : ℝ) < ((↑(k + 1) : ℝ) - 1 / 2) / ((↑(k + 1) : ℝ) + 1) :=
      div_pos hnum (by positivity)
    have hle : ((↑(k + 1) : ℝ) - 1 / 2) / ((↑(k + 1) : ℝ) + 1) ≤ 1 := by
      rw [div_le_one (by positivity)]
      linarith
    rw [heq, abs_mul, abs_of_pos hfac_pos]
    exact mul_le_of_le_one_right (abs_nonneg _) hle

theorem lattice_sqrt_exp_decay (G : SimpleGraph V) [DecidableRel G.Adj]
    {Δ m : ℝ} (hΔ : 0 < Δ) (hm : 0 < m) (hdeg : ∀ v, (G.degree v : ℝ) ≤ Δ)
    {u v : V} (hreach : G.Reachable u v) :
    |(matSqrt (massivePrecision_posDef G hm)) u v| ≤
      (2 * Real.sqrt (m ^ 2 + Δ)) * (Δ / (m ^ 2 + Δ)) ^ (G.dist u v) := by
  let α : ℝ := m ^ 2 + Δ
  let ρ : ℝ := Δ / α
  let b : ℕ → ℝ := fun k => (-1) ^ k * Ring.choose (1 / 2 : ℝ) k
  have hα : 0 < α := by positivity
  have hρ_nonneg : 0 ≤ ρ := by positivity
  have hρ_lt : ρ < 1 := by
    rw [div_lt_one hα]
    linarith [sq_pos_of_pos hm]
  have hbinom : ∀ t : ℝ, |t| ≤ ρ → HasSum (fun k : ℕ => b k * t ^ k) (Real.sqrt (1 - t)) := by
    intro t ht
    have ht_ball : -t ∈ Metric.eball (0 : ℝ) 1 := by
      rw [← ENNReal.ofReal_one, Metric.eball_ofReal, Metric.mem_ball, Real.dist_eq, sub_zero, abs_neg]
      exact lt_of_le_of_lt ht hρ_lt
    have hs := (Real.one_add_rpow_hasFPowerSeriesOnBall_zero (a := (1 / 2 : ℝ))).hasSum ht_ball
    have h1t : (1 + (0 + -t)) ^ (1 / 2 : ℝ) = Real.sqrt (1 - t) := by
      rw [zero_add, ← sub_eq_add_neg, Real.sqrt_eq_rpow]
    rw [h1t] at hs
    refine hs.congr_fun fun k => ?_
    rw [binomialSeries_apply]
    simp only [smul_eq_mul, List.prod_ofFn, Finset.prod_const, Finset.card_univ, Fintype.card_fin]
    rw [neg_eq_neg_one_mul t, mul_pow]
    dsimp only [b]
    ring
  have hseries : ∀ t : ℝ, |t| ≤ ρ →
      HasSum (fun k : ℕ => (Real.sqrt α * b k) * t ^ k) (Real.sqrt (α * (1 - t))) := by
    intro t ht
    rw [Real.sqrt_mul hα.le]
    simpa [mul_assoc] using (hbinom t ht).mul_left (Real.sqrt α)
  have hsum_abs_b : HasSum (fun k : ℕ => |b k| * ρ ^ k) (2 - Real.sqrt (1 - ρ)) := by
    have h2 : HasSum (fun k : ℕ => if k = 0 then (2 : ℝ) else 0) 2 := hasSum_ite_eq 0 2
    have hsub := h2.sub (hbinom ρ (by rw [abs_of_nonneg hρ_nonneg]))
    refine hsub.congr_fun fun k => ?_
    rcases k with _ | k
    · simp [b]
      norm_num
    · have hneg := sqrtCoeff_neg_of_pos (Nat.succ_pos k)
      change |b (k + 1)| * ρ ^ (k + 1) = (if k + 1 = 0 then (2 : ℝ) else 0) - b (k + 1) * ρ ^ (k + 1)
      have hne : (if k + 1 = 0 then (2 : ℝ) else 0) = 0 :=
        ite_eq_right_iff.mpr fun h => absurd h (Nat.succ_ne_zero k)
      rw [hne, zero_sub, abs_of_neg hneg, neg_mul]
  have hB_sum : Summable (fun k : ℕ => (Real.sqrt α * |b k|) * ρ ^ k) := by
    have h := hsum_abs_b.summable.mul_left (Real.sqrt α)
    refine h.congr fun k => by ring
  unfold matSqrt
  have hbd := cfc_massivePrecision_entry_bound G hΔ hm hdeg
    Real.sqrt
    (fun k => Real.sqrt α * b k)
    (fun k => Real.sqrt α * |b k|)
    hseries
    (fun k => by rw [abs_mul, abs_of_nonneg (Real.sqrt_nonneg _)])
    hB_sum hreach
  refine hbd.trans ?_
  have hterm_le : ∀ n : ℕ,
      (Real.sqrt α * |b (n + G.dist u v)|) * ρ ^ (n + G.dist u v) ≤
        ρ ^ G.dist u v * ((Real.sqrt α * |b n|) * ρ ^ n) := by
    intro n
    have hb_le : |b (n + G.dist u v)| ≤ |b n| := abs_sqrtCoeff_antitone (Nat.le_add_right n (G.dist u v))
    rw [pow_add]
    have h1 : Real.sqrt α * |b (n + G.dist u v)| ≤ Real.sqrt α * |b n| :=
      mul_le_mul_of_nonneg_left hb_le (Real.sqrt_nonneg _)
    calc Real.sqrt α * |b (n + G.dist u v)| * (ρ ^ n * ρ ^ G.dist u v)
        ≤ Real.sqrt α * |b n| * (ρ ^ n * ρ ^ G.dist u v) :=
          mul_le_mul_of_nonneg_right h1 (mul_nonneg (pow_nonneg hρ_nonneg _) (pow_nonneg hρ_nonneg _))
      _ = ρ ^ G.dist u v * (Real.sqrt α * |b n| * ρ ^ n) := by ring
  have hsum_maj : Summable (fun n : ℕ => ρ ^ G.dist u v * ((Real.sqrt α * |b n|) * ρ ^ n)) :=
    hB_sum.mul_left _
  have htsum_eq_shift :
      (∑' n : ℕ, (Real.sqrt α * |b (G.dist u v + n)|) * ρ ^ (G.dist u v + n)) =
        ∑' n : ℕ, (Real.sqrt α * |b (n + G.dist u v)|) * ρ ^ (n + G.dist u v) := by
    congr 1; ext n; rw [Nat.add_comm]
  rw [htsum_eq_shift]
  have hsum_le := ((summable_nat_add_iff (G.dist u v)).mpr hB_sum).tsum_le_tsum hterm_le hsum_maj
  refine hsum_le.trans ?_
  rw [tsum_mul_left]
  have htsum_eq : ∑' n : ℕ, Real.sqrt α * |b n| * ρ ^ n = Real.sqrt α * (2 - Real.sqrt (1 - ρ)) := by
    have h := (hsum_abs_b.mul_left (Real.sqrt α)).tsum_eq
    refine Eq.trans ?_ h
    congr 1; ext n; ring
  rw [htsum_eq]
  have h2le : 2 - Real.sqrt (1 - ρ) ≤ 2 := by
    linarith [Real.sqrt_nonneg (1 - ρ)]
  calc ρ ^ G.dist u v * (Real.sqrt α * (2 - Real.sqrt (1 - ρ)))
      ≤ ρ ^ G.dist u v * (Real.sqrt α * 2) := by gcongr
    _ = 2 * Real.sqrt α * ρ ^ G.dist u v := by ring

lemma matInvSqrt_massivePrecision_eq_zero_of_not_reachable (G : SimpleGraph V) [DecidableRel G.Adj]
    {Δ m : ℝ} (hΔ : 0 < Δ) (hm : 0 < m) (hdeg : ∀ v, (G.degree v : ℝ) ≤ Δ)
    {u v : V} (hnr : ¬ G.Reachable u v) :
    (matInvSqrt (massivePrecision_posDef G hm)) u v = 0 := by
  let α : ℝ := m ^ 2 + Δ
  let ρ : ℝ := Δ / α
  let c : ℕ → ℝ := fun k => Ring.choose ((1 / 2 : ℝ) + k - 1) k
  have hα : 0 < α := by positivity
  have hρ_lt : ρ < 1 := by rw [div_lt_one hα]; linarith [sq_pos_of_pos hm]
  have hseries : ∀ t : ℝ, |t| ≤ ρ →
      HasSum (fun k : ℕ => ((Real.sqrt α)⁻¹ * c k) * t ^ k) ((Real.sqrt (α * (1 - t)))⁻¹) := by
    intro t ht
    have ht_ball : t ∈ Metric.eball (0 : ℝ) 1 := by
      rw [← ENNReal.ofReal_one, Metric.eball_ofReal, Metric.mem_ball, Real.dist_eq, sub_zero]
      exact lt_of_le_of_lt ht hρ_lt
    have hs := (Real.one_div_one_sub_rpow_hasFPowerSeriesOnBall_zero (1 / 2 : ℝ)).hasSum ht_ball
    have hval : 1 / (1 - (0 + t)) ^ (1 / 2 : ℝ) = (Real.sqrt (1 - t))⁻¹ := by
      rw [zero_add, one_div, Real.sqrt_eq_rpow]
    rw [hval] at hs
    have hmul : (Real.sqrt α)⁻¹ * (Real.sqrt (1 - t))⁻¹ = (Real.sqrt (α * (1 - t)))⁻¹ := by
      rw [← mul_inv, Real.sqrt_mul hα.le]
    rw [← hmul]
    have hs' := hs.mul_left (Real.sqrt α)⁻¹
    refine hs'.congr_fun fun k => ?_
    simp [c, FormalMultilinearSeries.ofScalars]
    ring
  exact cfc_massivePrecision_entry_eq_zero_of_not_reachable G hΔ hm hdeg
    (fun t => (Real.sqrt t)⁻¹) (fun k => (Real.sqrt α)⁻¹ * c k) hseries hnr

lemma matSqrt_massivePrecision_eq_zero_of_not_reachable (G : SimpleGraph V) [DecidableRel G.Adj]
    {Δ m : ℝ} (hΔ : 0 < Δ) (hm : 0 < m) (hdeg : ∀ v, (G.degree v : ℝ) ≤ Δ)
    {u v : V} (hnr : ¬ G.Reachable u v) :
    (matSqrt (massivePrecision_posDef G hm)) u v = 0 := by
  let α : ℝ := m ^ 2 + Δ
  let ρ : ℝ := Δ / α
  let b : ℕ → ℝ := fun k => (-1) ^ k * Ring.choose (1 / 2 : ℝ) k
  have hα : 0 < α := by positivity
  have hρ_lt : ρ < 1 := by rw [div_lt_one hα]; linarith [sq_pos_of_pos hm]
  have hseries : ∀ t : ℝ, |t| ≤ ρ →
      HasSum (fun k : ℕ => (Real.sqrt α * b k) * t ^ k) (Real.sqrt (α * (1 - t))) := by
    intro t ht
    have ht_ball : -t ∈ Metric.eball (0 : ℝ) 1 := by
      rw [← ENNReal.ofReal_one, Metric.eball_ofReal, Metric.mem_ball, Real.dist_eq, sub_zero, abs_neg]
      exact lt_of_le_of_lt ht hρ_lt
    have hs := (Real.one_add_rpow_hasFPowerSeriesOnBall_zero (a := (1 / 2 : ℝ))).hasSum ht_ball
    have h1t : (1 + (0 + -t)) ^ (1 / 2 : ℝ) = Real.sqrt (1 - t) := by
      rw [zero_add, ← sub_eq_add_neg, Real.sqrt_eq_rpow]
    rw [h1t] at hs
    rw [Real.sqrt_mul hα.le]
    have hs' := hs.mul_left (Real.sqrt α)
    refine hs'.congr_fun fun k => ?_
    rw [binomialSeries_apply]
    simp only [smul_eq_mul, List.prod_ofFn, Finset.prod_const, Finset.card_univ, Fintype.card_fin]
    rw [neg_eq_neg_one_mul t, mul_pow]
    dsimp only [b]
    ring
  exact cfc_massivePrecision_entry_eq_zero_of_not_reachable G hΔ hm hdeg
    Real.sqrt (fun k => Real.sqrt α * b k) hseries hnr

end ExponentialDecay

section SpectralInequalities

variable {ι : Type*} [Fintype ι] [DecidableEq ι]

/-- For any real symmetric positive-semidefinite matrix `Z`, the sum of square roots of its
eigenvalues is at most the sum of square roots of its diagonal entries. -/
theorem sum_sqrt_eigenvalues_le_sum_sqrt_diag {Z : Matrix ι ι ℝ} (hZ : Z.PosSemidef) :
    ∑ k : ι, Real.sqrt (hZ.isHermitian.eigenvalues k) ≤ ∑ u : ι, Real.sqrt (Z u u) := by
  let U : Matrix ι ι ℝ := hZ.isHermitian.eigenvectorUnitary
  let μ : ι → ℝ := hZ.isHermitian.eigenvalues
  have hspec : Z = U * Matrix.diagonal μ * Uᵀ := by
    simpa [U, μ, Unitary.conjStarAlgAut_apply, RCLike.ofReal_real_eq_id, star_eq_conjTranspose,
      conjTranspose_eq_transpose_of_trivial] using hZ.isHermitian.spectral_theorem
  have hUTU : Uᵀ * U = 1 := by
    have h := Unitary.coe_star_mul_self hZ.isHermitian.eigenvectorUnitary
    simpa [U, star_eq_conjTranspose, conjTranspose_eq_transpose_of_trivial] using h
  have hUUT : U * Uᵀ = 1 := by
    have h := Unitary.coe_mul_star_self hZ.isHermitian.eigenvectorUnitary
    simpa [U, star_eq_conjTranspose, conjTranspose_eq_transpose_of_trivial] using h
  have hdiag : ∀ u : ι, Z u u = ∑ k : ι, (U u k) ^ 2 * μ k := by
    intro u
    conv_lhs => rw [hspec]
    rw [Matrix.mul_assoc, Matrix.mul_apply]
    refine Finset.sum_congr rfl fun k _ => ?_
    simp [Matrix.diagonal_mul, Matrix.transpose_apply, sq]
    ring
  have hrow : ∀ u : ι, ∑ k : ι, (U u k) ^ 2 = 1 := by
    intro u
    have h := congrFun (congrFun hUUT u) u
    simpa [Matrix.mul_apply, Matrix.transpose_apply, sq] using h
  have hcol : ∀ k : ι, ∑ u : ι, (U u k) ^ 2 = 1 := by
    intro k
    have h := congrFun (congrFun hUTU k) k
    simpa [Matrix.mul_apply, Matrix.transpose_apply, sq] using h
  have hpoint : ∀ u : ι, ∑ k : ι, (U u k) ^ 2 * Real.sqrt (μ k) ≤ Real.sqrt (Z u u) := by
    intro u
    refine Real.le_sqrt_of_sq_le ?_
    have hrewrite : ∑ k : ι, (U u k) ^ 2 * Real.sqrt (μ k) =
        ∑ k : ι, U u k * (U u k * Real.sqrt (μ k)) := by
      refine Finset.sum_congr rfl fun k _ => by ring
    rw [hrewrite]
    have hcs := Finset.sum_mul_sq_le_sq_mul_sq Finset.univ
      (fun k => U u k) (fun k => U u k * Real.sqrt (μ k))
    refine hcs.trans_eq ?_
    rw [hrow u, one_mul, hdiag u]
    refine Finset.sum_congr rfl fun k _ => ?_
    rw [mul_pow, Real.sq_sqrt (hZ.eigenvalues_nonneg k)]
  have hsum : ∑ u : ι, ∑ k : ι, (U u k) ^ 2 * Real.sqrt (μ k) ≤ ∑ u : ι, Real.sqrt (Z u u) :=
    Finset.sum_le_sum fun u _ => hpoint u
  refine le_trans ?_ hsum
  rw [Finset.sum_comm]
  refine le_of_eq (Finset.sum_congr rfl fun k _ => ?_)
  rw [← Finset.sum_mul, hcol k, one_mul]

/-- Courant–Fischer eigenvalue monotonicity: if `B ≤ C` in the Loewner order on real symmetric
matrices, then the ordered eigenvalues satisfy `hB.eigenvalues₀ k ≤ hC.eigenvalues₀ k`. -/
lemma eigenvalues₀_le_of_posSemidef_sub {B C : Matrix ι ι ℝ}
    (hB : B.IsHermitian) (hC : C.IsHermitian) (hBC : (C - B).PosSemidef)
    (k : Fin (Fintype.card ι)) :
    hB.eigenvalues₀ k ≤ hC.eigenvalues₀ k := by
  let n : ℕ := Fintype.card ι
  let e : Fin n ≃ ι := Fintype.equivOfCardEq (Fintype.card_fin n)
  let u : OrthonormalBasis (Fin n) ℝ (EuclideanSpace ℝ ι) := hB.eigenvectorBasis.reindex e.symm
  let v : OrthonormalBasis (Fin n) ℝ (EuclideanSpace ℝ ι) := hC.eigenvectorBasis.reindex e.symm
  have hu_eig : ∀ i : Fin n, B *ᵥ (u i).ofLp = hB.eigenvalues₀ i • (u i).ofLp := by
    intro i
    have hmul := hB.mulVec_eigenvectorBasis (e i)
    have hval : hB.eigenvalues (e i) = hB.eigenvalues₀ i := by
      dsimp only [Matrix.IsHermitian.eigenvalues, e]
      rw [Equiv.symm_apply_apply]
    simpa [u, hval] using hmul
  have hv_eig : ∀ j : Fin n, C *ᵥ (v j).ofLp = hC.eigenvalues₀ j • (v j).ofLp := by
    intro j
    have hmul := hC.mulVec_eigenvectorBasis (e j)
    have hval : hC.eigenvalues (e j) = hC.eigenvalues₀ j := by
      dsimp only [Matrix.IsHermitian.eigenvalues, e]
      rw [Equiv.symm_apply_apply]
    simpa [v, hval] using hmul
  let S₁ : Submodule ℝ (EuclideanSpace ℝ ι) :=
    Submodule.span ℝ (Set.range fun i : {i : Fin n // i ≤ k} => u i.1)
  let S₂ : Submodule ℝ (EuclideanSpace ℝ ι) :=
    Submodule.span ℝ (Set.range fun j : {j : Fin n // k ≤ j} => v j.1)
  have hli₁ : LinearIndependent ℝ (fun i : {i : Fin n // i ≤ k} => u i.1) :=
    u.orthonormal.linearIndependent.comp Subtype.val Subtype.coe_injective
  have hli₂ : LinearIndependent ℝ (fun j : {j : Fin n // k ≤ j} => v j.1) :=
    v.orthonormal.linearIndependent.comp Subtype.val Subtype.coe_injective
  have hfin₁ : Module.finrank ℝ S₁ = Fintype.card {i : Fin n // i ≤ k} :=
    finrank_span_eq_card hli₁
  have hfin₂ : Module.finrank ℝ S₂ = Fintype.card {j : Fin n // k ≤ j} :=
    finrank_span_eq_card hli₂
  have hcard : Fintype.card {i : Fin n // i ≤ k} + Fintype.card {j : Fin n // k ≤ j} = n + 1 := by
    let A₁ : Finset (Fin n) := Finset.univ.filter (· ≤ k)
    let A₂ : Finset (Fin n) := Finset.univ.filter (k ≤ ·)
    have hU : A₁ ∪ A₂ = Finset.univ := by
      ext i
      simp only [A₁, A₂, Finset.mem_union, Finset.mem_filter, Finset.mem_univ, true_and]
      exact iff_of_true (le_total i k) trivial
    have hI : A₁ ∩ A₂ = {k} := by
      ext i
      simp only [A₁, A₂, Finset.mem_inter, Finset.mem_filter, Finset.mem_univ, true_and,
        Finset.mem_singleton]
      exact (@le_antisymm_iff (Fin n) _ i k).symm
    have hsum := Finset.card_union_add_card_inter A₁ A₂
    rw [hU, hI, Finset.card_univ, Finset.card_singleton, Fintype.card_fin] at hsum
    have hc₁ : A₁.card = Fintype.card {i : Fin n // i ≤ k} := by
      simp [A₁, Fintype.card_subtype]
    have hc₂ : A₂.card = Fintype.card {j : Fin n // k ≤ j} := by
      simp [A₂, Fintype.card_subtype]
    omega
  have hsup_le : Module.finrank ℝ (S₁ ⊔ S₂ : Submodule ℝ (EuclideanSpace ℝ ι)) ≤ n := by
    calc Module.finrank ℝ (S₁ ⊔ S₂ : Submodule ℝ (EuclideanSpace ℝ ι))
        ≤ Module.finrank ℝ (EuclideanSpace ℝ ι) := Submodule.finrank_le _
      _ = n := finrank_euclideanSpace
  have hinf_pos : 0 < Module.finrank ℝ (S₁ ⊓ S₂ : Submodule ℝ (EuclideanSpace ℝ ι)) := by
    have h := Submodule.finrank_sup_add_finrank_inf_eq S₁ S₂
    omega
  have hinf_ne : (S₁ ⊓ S₂ : Submodule ℝ (EuclideanSpace ℝ ι)) ≠ ⊥ := by
    intro hbot
    rw [hbot, finrank_bot] at hinf_pos
    exact Nat.lt_irrefl 0 hinf_pos
  obtain ⟨x, hx_mem, hx_ne⟩ := Submodule.exists_mem_ne_zero_of_ne_bot hinf_ne
  obtain ⟨hx₁, hx₂⟩ := Submodule.mem_inf.mp hx_mem
  have hrepr_B : x.ofLp ⬝ᵥ (B *ᵥ x.ofLp) = ∑ i : Fin n, hB.eigenvalues₀ i * ⟪u i, x⟫ ^ 2 := by
    have hbx : Matrix.toEuclideanCLM (𝕜 := ℝ) B x =
        ∑ i : Fin n, (hB.eigenvalues₀ i * ⟪u i, x⟫) • u i := by
      conv_lhs => rw [← u.sum_repr' x]
      rw [map_sum]
      refine Finset.sum_congr rfl fun i _ => ?_
      rw [map_smul]
      have hT : Matrix.toEuclideanCLM (𝕜 := ℝ) B (u i) = hB.eigenvalues₀ i • u i := by
        apply WithLp.ofLp_injective
        simpa [Matrix.ofLp_toEuclideanCLM] using hu_eig i
      rw [hT, smul_smul, mul_comm]
    rw [← Matrix.inner_toEuclideanCLM B x x, hbx, inner_sum]
    refine Finset.sum_congr rfl fun i _ => ?_
    rw [inner_smul_right, real_inner_comm x (u i)]
    ring
  have hrepr_C : x.ofLp ⬝ᵥ (C *ᵥ x.ofLp) = ∑ j : Fin n, hC.eigenvalues₀ j * ⟪v j, x⟫ ^ 2 := by
    have hcx : Matrix.toEuclideanCLM (𝕜 := ℝ) C x =
        ∑ j : Fin n, (hC.eigenvalues₀ j * ⟪v j, x⟫) • v j := by
      conv_lhs => rw [← v.sum_repr' x]
      rw [map_sum]
      refine Finset.sum_congr rfl fun j _ => ?_
      rw [map_smul]
      have hT : Matrix.toEuclideanCLM (𝕜 := ℝ) C (v j) = hC.eigenvalues₀ j • v j := by
        apply WithLp.ofLp_injective
        simpa [Matrix.ofLp_toEuclideanCLM] using hv_eig j
      rw [hT, smul_smul, mul_comm]
    rw [← Matrix.inner_toEuclideanCLM C x x, hcx, inner_sum]
    refine Finset.sum_congr rfl fun j _ => ?_
    rw [inner_smul_right, real_inner_comm x (v j)]
    ring
  have hnorm_u : ‖x‖ ^ 2 = ∑ i : Fin n, ⟪u i, x⟫ ^ 2 := by
    calc ‖x‖ ^ 2 = ⟪x, x⟫ := (real_inner_self_eq_norm_sq x).symm
      _ = ⟪x, ∑ i : Fin n, ⟪u i, x⟫ • u i⟫ := by rw [u.sum_repr' x]
      _ = ∑ i : Fin n, ⟪u i, x⟫ * ⟪x, u i⟫ := by simp [inner_sum, inner_smul_right]
      _ = ∑ i : Fin n, ⟪u i, x⟫ ^ 2 := by
          refine Finset.sum_congr rfl fun i _ => by rw [real_inner_comm, sq]
  have hnorm_v : ‖x‖ ^ 2 = ∑ j : Fin n, ⟪v j, x⟫ ^ 2 := by
    calc ‖x‖ ^ 2 = ⟪x, x⟫ := (real_inner_self_eq_norm_sq x).symm
      _ = ⟪x, ∑ j : Fin n, ⟪v j, x⟫ • v j⟫ := by rw [v.sum_repr' x]
      _ = ∑ j : Fin n, ⟪v j, x⟫ * ⟪x, v j⟫ := by simp [inner_sum, inner_smul_right]
      _ = ∑ j : Fin n, ⟪v j, x⟫ ^ 2 := by
          refine Finset.sum_congr rfl fun j _ => by rw [real_inner_comm, sq]
  have hx₁_zero : ∀ i : Fin n, ¬ i ≤ k → ⟪u i, x⟫ = 0 := by
    intro i hi
    refine Submodule.span_induction (p := fun y _ => ⟪u i, y⟫ = 0) ?_ ?_ ?_ ?_ hx₁
    · rintro y ⟨i', rfl⟩
      have hne : i ≠ i'.1 := fun heq => hi (heq ▸ i'.2)
      exact u.orthonormal.2 hne
    · exact inner_zero_right _
    · intro a b _ _ ha hb; rw [inner_add_right, ha, hb, add_zero]
    · intro c a _ ha; rw [inner_smul_right, ha, mul_zero]
  have hx₂_zero : ∀ j : Fin n, ¬ k ≤ j → ⟪v j, x⟫ = 0 := by
    intro j hj
    refine Submodule.span_induction (p := fun y _ => ⟪v j, y⟫ = 0) ?_ ?_ ?_ ?_ hx₂
    · rintro y ⟨j', rfl⟩
      have hne : j ≠ j'.1 := fun heq => hj (heq ▸ j'.2)
      exact v.orthonormal.2 hne
    · exact inner_zero_right _
    · intro a b _ _ ha hb; rw [inner_add_right, ha, hb, add_zero]
    · intro c a _ ha; rw [inner_smul_right, ha, mul_zero]
  have hlower : hB.eigenvalues₀ k * ‖x‖ ^ 2 ≤ x.ofLp ⬝ᵥ (B *ᵥ x.ofLp) := by
    rw [hnorm_u, hrepr_B, Finset.mul_sum]
    refine Finset.sum_le_sum fun i _ => ?_
    by_cases hik : i ≤ k
    · exact mul_le_mul_of_nonneg_right (hB.eigenvalues₀_antitone hik) (sq_nonneg _)
    · simp [hx₁_zero i hik]
  have hupper : x.ofLp ⬝ᵥ (C *ᵥ x.ofLp) ≤ hC.eigenvalues₀ k * ‖x‖ ^ 2 := by
    rw [hnorm_v, hrepr_C, Finset.mul_sum]
    refine Finset.sum_le_sum fun j _ => ?_
    by_cases hkj : k ≤ j
    · exact mul_le_mul_of_nonneg_right (hC.eigenvalues₀_antitone hkj) (sq_nonneg _)
    · simp [hx₂_zero j hkj]
  have hBC_quad : x.ofLp ⬝ᵥ (B *ᵥ x.ofLp) ≤ x.ofLp ⬝ᵥ (C *ᵥ x.ofLp) := by
    have h := hBC.dotProduct_mulVec_nonneg x.ofLp
    simp only [sub_mulVec, dotProduct_sub, star_trivial] at h
    linarith
  have hnorm_pos : 0 < ‖x‖ ^ 2 := sq_pos_of_pos (norm_pos_iff.mpr hx_ne)
  exact le_of_mul_le_mul_right (hlower.trans (hBC_quad.trans hupper)) hnorm_pos

lemma sum_sqrt_eigenvalues_mono {B C : Matrix ι ι ℝ}
    (hB : B.PosSemidef) (hC : C.IsHermitian) (hBC : (C - B).PosSemidef) :
    ∑ i : ι, Real.sqrt (hB.isHermitian.eigenvalues i) ≤
      ∑ i : ι, Real.sqrt (hC.eigenvalues i) := by
  let n : ℕ := Fintype.card ι
  let e : Fin n ≃ ι := Fintype.equivOfCardEq (Fintype.card_fin n)
  have hsumB : ∑ i : ι, Real.sqrt (hB.isHermitian.eigenvalues i) =
      ∑ k : Fin n, Real.sqrt (hB.isHermitian.eigenvalues₀ k) :=
    Fintype.sum_equiv e.symm _ (fun k => Real.sqrt (hB.isHermitian.eigenvalues₀ k)) fun _ => rfl
  have hsumC : ∑ i : ι, Real.sqrt (hC.eigenvalues i) =
      ∑ k : Fin n, Real.sqrt (hC.eigenvalues₀ k) :=
    Fintype.sum_equiv e.symm _ (fun k => Real.sqrt (hC.eigenvalues₀ k)) fun _ => rfl
  rw [hsumB, hsumC]
  exact Finset.sum_le_sum fun k _ =>
    Real.sqrt_le_sqrt (eigenvalues₀_le_of_posSemidef_sub hB.isHermitian hC hBC k)

end SpectralInequalities

section SubregionEntropy

variable {V : Type*} [Fintype V] [DecidableEq V]

/-- Ground-state position covariance `X = (1/2) • (L + m^2 I)^{-1/2}` (in units `ħ = 1`). -/
noncomputable def groundStateX (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ} (hm : 0 < m) :
    Matrix V V ℝ :=
  (1 / 2 : ℝ) • matInvSqrt (massivePrecision_posDef G hm)

/-- Ground-state momentum covariance `P = (1/2) • (L + m^2 I)^{1/2}` (in units `ħ = 1`). -/
noncomputable def groundStateP (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ} (hm : 0 < m) :
    Matrix V V ℝ :=
  (1 / 2 : ℝ) • matSqrt (massivePrecision_posDef G hm)

/-- Subregion restriction `X_A` of `groundStateX` to `A : Finset V`. -/
noncomputable def subregionX (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ} (hm : 0 < m)
    (A : Finset V) : Matrix A A ℝ :=
  (groundStateX G hm).submatrix Subtype.val Subtype.val

/-- Subregion restriction `P_A` of `groundStateP` to `A : Finset V`. -/
noncomputable def subregionP (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ} (hm : 0 < m)
    (A : Finset V) : Matrix A A ℝ :=
  (groundStateP G hm).submatrix Subtype.val Subtype.val

lemma groundStateX_posDef (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ} (hm : 0 < m) :
    (groundStateX G hm).PosDef :=
  (matInvSqrt_posDef (massivePrecision_posDef G hm)).smul (by norm_num)

lemma groundStateP_posDef (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ} (hm : 0 < m) :
    (groundStateP G hm).PosDef :=
  (matSqrt_posDef (massivePrecision_posDef G hm)).smul (by norm_num)

lemma groundStateX_isSymm (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ} (hm : 0 < m) :
    (groundStateX G hm).IsSymm :=
  (groundStateX_posDef G hm).isHermitian

lemma groundStateP_isSymm (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ} (hm : 0 < m) :
    (groundStateP G hm).IsSymm :=
  (groundStateP_posDef G hm).isHermitian

lemma groundStateX_mul_groundStateP (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ}
    (hm : 0 < m) :
    groundStateX G hm * groundStateP G hm = (1 / 4 : ℝ) • (1 : Matrix V V ℝ) := by
  unfold groundStateX groundStateP
  rw [Matrix.smul_mul, Matrix.mul_smul, matInvSqrt_mul_matSqrt, smul_smul]
  norm_num

lemma groundStateP_mul_groundStateX (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ}
    (hm : 0 < m) :
    groundStateP G hm * groundStateX G hm = (1 / 4 : ℝ) • (1 : Matrix V V ℝ) := by
  unfold groundStateX groundStateP
  rw [Matrix.smul_mul, Matrix.mul_smul, matSqrt_mul_matInvSqrt, smul_smul]
  norm_num

lemma subregionX_posDef (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ} (hm : 0 < m)
    (A : Finset V) : (subregionX G hm A).PosDef :=
  (groundStateX_posDef G hm).submatrix Subtype.coe_injective

lemma subregionP_posDef (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ} (hm : 0 < m)
    (A : Finset V) : (subregionP G hm A).PosDef :=
  (groundStateP_posDef G hm).submatrix Subtype.coe_injective

lemma massivePrecision_eigenvalues_ge (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ}
    (hm : 0 < m) (i : V) :
    m ^ 2 ≤ (massivePrecision_posDef G hm).isHermitian.eigenvalues i := by
  have hA := massivePrecision_posDef G hm
  let v := hA.isHermitian.eigenvectorBasis i
  have heig := hA.isHermitian.eigenvalues_eq i
  have hnorm : v.ofLp ⬝ᵥ v.ofLp = 1 := by
    have h := hA.isHermitian.eigenvectorBasis.orthonormal.1 i
    rw [EuclideanSpace.norm_eq, Real.sqrt_eq_one] at h
    simpa [dotProduct, sq] using h
  have hge := massivePrecision_quadForm_ge G m v.ofLp
  simp only [star_trivial, RCLike.re_to_real] at heig
  rw [← heig, hnorm, mul_one] at hge
  exact hge

lemma groundStateX_quadForm_le (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ}
    (hm : 0 < m) (x : V → ℝ) :
    x ⬝ᵥ (groundStateX G hm *ᵥ x) ≤ (1 / (2 * m)) * (x ⬝ᵥ x) := by
  have hA := massivePrecision_posDef G hm
  let U : Matrix V V ℝ := hA.isHermitian.eigenvectorUnitary
  let lamA : V → ℝ := hA.isHermitian.eigenvalues
  have hspecX : groundStateX G hm =
      (1 / 2 : ℝ) • (U * Matrix.diagonal (fun i => (Real.sqrt (lamA i))⁻¹) * Uᵀ) := by
    unfold groundStateX matInvSqrt
    rw [hA.isHermitian.cfc_eq, Matrix.IsHermitian.cfc, Unitary.conjStarAlgAut_apply]
    simp only [RCLike.ofReal_real_eq_id, star_eq_conjTranspose,
      conjTranspose_eq_transpose_of_trivial]
    rfl
  have hdiff : ((1 / (2 * m)) • (1 : Matrix V V ℝ) - groundStateX G hm).PosSemidef := by
    have hUUT : U * Uᵀ = 1 := by
      have h := Unitary.coe_mul_star_self hA.isHermitian.eigenvectorUnitary
      simpa [U, star_eq_conjTranspose, conjTranspose_eq_transpose_of_trivial] using h
    have h1 : (1 / (2 * m)) • (1 : Matrix V V ℝ) =
        U * Matrix.diagonal (fun _ => 1 / (2 * m)) * Uᵀ := by
      calc (1 / (2 * m)) • (1 : Matrix V V ℝ)
          = (1 / (2 * m)) • (U * Uᵀ) := by rw [hUUT]
        _ = U * ((1 / (2 * m)) • 1) * Uᵀ := by simp
        _ = U * Matrix.diagonal (fun _ => 1 / (2 * m)) * Uᵀ := by
            congr 2; ext i j; by_cases hij : i = j <;> simp [hij]
    have hX' : groundStateX G hm =
        U * Matrix.diagonal (fun i => (1 / 2) * (Real.sqrt (lamA i))⁻¹) * Uᵀ := by
      rw [hspecX, ← smul_mul_assoc, ← Matrix.mul_smul, ← Matrix.diagonal_smul]
      simp only [Pi.smul_def, smul_eq_mul]
    rw [h1, hX', ← Matrix.sub_mul, ← Matrix.mul_sub]
    have hdiag_psd : (Matrix.diagonal (fun i => 1 / (2 * m) - (1 / 2) * (Real.sqrt (lamA i))⁻¹)).PosSemidef := by
      rw [Matrix.posSemidef_diagonal_iff]
      intro i
      have hsqrt_ge : m ≤ Real.sqrt (lamA i) := by
        simpa [Real.sqrt_sq hm.le] using Real.sqrt_le_sqrt (massivePrecision_eigenvalues_ge G hm i)
      have hinv_le : (Real.sqrt (lamA i))⁻¹ ≤ m⁻¹ :=
        (inv_le_inv₀ (Real.sqrt_pos.mpr (hA.eigenvalues_pos i)) hm).mpr hsqrt_ge
      linarith [show (1 / (2 * m) : ℝ) = (1 / 2) * m⁻¹ by ring]
    have hU_psd := hdiag_psd.mul_mul_conjTranspose_same U
    rw [conjTranspose_eq_transpose_of_trivial] at hU_psd
    have heq_diag : Matrix.diagonal (fun _ : V => 1 / (2 * m)) -
        Matrix.diagonal (fun i => (1 / 2) * (Real.sqrt (lamA i))⁻¹) =
        Matrix.diagonal (fun i => 1 / (2 * m) - (1 / 2) * (Real.sqrt (lamA i))⁻¹) := by
      ext i j; by_cases hij : i = j <;> simp [hij]
    rw [heq_diag]
    exact hU_psd
  have hq := hdiff.dotProduct_mulVec_nonneg x
  simp only [sub_mulVec, dotProduct_sub, smul_mulVec, one_mulVec, dotProduct_smul,
    smul_eq_mul, star_trivial] at hq
  linarith

lemma groundStateP_quadForm_ge (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ}
    (hm : 0 < m) (x : V → ℝ) :
    (m / 2) * (x ⬝ᵥ x) ≤ x ⬝ᵥ (groundStateP G hm *ᵥ x) := by
  have hA := massivePrecision_posDef G hm
  let U : Matrix V V ℝ := hA.isHermitian.eigenvectorUnitary
  let lamA : V → ℝ := hA.isHermitian.eigenvalues
  have hdiff : (groundStateP G hm - (m / 2) • (1 : Matrix V V ℝ)).PosSemidef := by
    have hUUT : U * Uᵀ = 1 := by
      have h := Unitary.coe_mul_star_self hA.isHermitian.eigenvectorUnitary
      simpa [U, star_eq_conjTranspose, conjTranspose_eq_transpose_of_trivial] using h
    have hspecP : groundStateP G hm =
        (1 / 2 : ℝ) • (U * Matrix.diagonal (fun i => Real.sqrt (lamA i)) * Uᵀ) := by
      unfold groundStateP matSqrt
      rw [hA.isHermitian.cfc_eq, Matrix.IsHermitian.cfc, Unitary.conjStarAlgAut_apply]
      simp only [RCLike.ofReal_real_eq_id, star_eq_conjTranspose,
        conjTranspose_eq_transpose_of_trivial]
      rfl
    have hP : groundStateP G hm =
        U * Matrix.diagonal (fun i => (1 / 2) * Real.sqrt (lamA i)) * Uᵀ := by
      rw [hspecP, ← smul_mul_assoc, ← Matrix.mul_smul, ← Matrix.diagonal_smul]
      simp only [Pi.smul_def, smul_eq_mul]
    have h1 : (m / 2) • (1 : Matrix V V ℝ) = U * Matrix.diagonal (fun _ => m / 2) * Uᵀ := by
      calc (m / 2) • (1 : Matrix V V ℝ)
          = (m / 2) • (U * Uᵀ) := by rw [hUUT]
        _ = U * ((m / 2) • 1) * Uᵀ := by simp
        _ = U * Matrix.diagonal (fun _ => m / 2) * Uᵀ := by
            congr 2; ext i j; by_cases hij : i = j <;> simp [hij]
    rw [hP, h1, ← Matrix.sub_mul, ← Matrix.mul_sub]
    have hdiag_psd : (Matrix.diagonal (fun i => (1 / 2) * Real.sqrt (lamA i) - m / 2)).PosSemidef := by
      rw [Matrix.posSemidef_diagonal_iff]
      intro i
      have hsqrt_ge : m ≤ Real.sqrt (lamA i) := by
        simpa [Real.sqrt_sq hm.le] using Real.sqrt_le_sqrt (massivePrecision_eigenvalues_ge G hm i)
      linarith
    have heq_diag : Matrix.diagonal (fun i => (1 / 2) * Real.sqrt (lamA i)) -
        Matrix.diagonal (fun _ : V => m / 2) =
        Matrix.diagonal (fun i => (1 / 2) * Real.sqrt (lamA i) - m / 2) := by
      ext i j; by_cases hij : i = j <;> simp [hij]
    have hU_psd := hdiag_psd.mul_mul_conjTranspose_same U
    rw [conjTranspose_eq_transpose_of_trivial] at hU_psd
    rw [heq_diag]
    exact hU_psd
  have hq := hdiff.dotProduct_mulVec_nonneg x
  simp only [sub_mulVec, dotProduct_sub, smul_mulVec, one_mulVec, dotProduct_smul,
    smul_eq_mul, star_trivial] at hq
  linarith

lemma subregionP_quadForm_ge (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ}
    (hm : 0 < m) (A : Finset V) (y : A → ℝ) :
    (m / 2) * (y ⬝ᵥ y) ≤ y ⬝ᵥ (subregionP G hm A *ᵥ y) := by
  let yExt : V → ℝ := fun v => if hv : v ∈ A then y ⟨v, hv⟩ else 0
  have hdot : yExt ⬝ᵥ yExt = y ⬝ᵥ y := by
    simp only [dotProduct, yExt]
    rw [← Finset.sum_add_sum_compl A]
    have hcompl : ∑ v ∈ Aᶜ, (if hv : v ∈ A then y ⟨v, hv⟩ else 0) *
        (if hv : v ∈ A then y ⟨v, hv⟩ else 0) = 0 := by
      refine Finset.sum_eq_zero fun v hv => ?_
      have hnv : v ∉ A := Finset.mem_compl.mp hv
      simp [hnv]
    rw [hcompl, add_zero, ← Finset.sum_attach A]
    refine Finset.sum_congr rfl fun u _ => ?_
    simp [u.2]
  have hquad : yExt ⬝ᵥ (groundStateP G hm *ᵥ yExt) = y ⬝ᵥ (subregionP G hm A *ᵥ y) := by
    simp only [dotProduct, mulVec, yExt]
    rw [← Finset.sum_add_sum_compl A]
    have hcompl : ∑ v ∈ Aᶜ, (if hv : v ∈ A then y ⟨v, hv⟩ else 0) *
        ∑ w : V, groundStateP G hm v w * (if hw : w ∈ A then y ⟨w, hw⟩ else 0) = 0 := by
      refine Finset.sum_eq_zero fun v hv => ?_
      simp [Finset.mem_compl.mp hv]
    rw [hcompl, add_zero, ← Finset.sum_attach A]
    refine Finset.sum_congr rfl fun u _ => ?_
    simp only [u.2, ↓reduceDIte, subregionP, Matrix.submatrix_apply]
    congr 1
    rw [← Finset.sum_add_sum_compl A]
    have hc : ∑ w ∈ Aᶜ, groundStateP G hm u.1 w * (if hw : w ∈ A then y ⟨w, hw⟩ else 0) = 0 := by
      refine Finset.sum_eq_zero fun w hw => ?_
      simp [Finset.mem_compl.mp hw]
    rw [hc, add_zero, ← Finset.sum_attach A]
    refine Finset.sum_congr rfl fun w _ => ?_
    simp [w.2]
  rw [← hdot, ← hquad]
  exact groundStateP_quadForm_ge G hm yExt

lemma subregionP_inv_quadForm_le (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ}
    (hm : 0 < m) (A : Finset V) (y : A → ℝ) :
    y ⬝ᵥ ((subregionP G hm A)⁻¹ *ᵥ y) ≤ (2 / m) * (y ⬝ᵥ y) := by
  let hPA := subregionP_posDef G hm A
  let w : A → ℝ := (subregionP G hm A)⁻¹ *ᵥ y
  have hmul_inv : subregionP G hm A * (subregionP G hm A)⁻¹ = 1 :=
    Matrix.mul_nonsing_inv _ ((Matrix.isUnit_iff_isUnit_det _).mp hPA.isUnit)
  have hPw : subregionP G hm A *ᵥ w = y := by
    rw [show w = (subregionP G hm A)⁻¹ *ᵥ y from rfl, mulVec_mulVec, hmul_inv, one_mulVec]
  have hge : (m / 2) * (w ⬝ᵥ w) ≤ w ⬝ᵥ y := by
    rw [← hPw]
    exact subregionP_quadForm_ge G hm A w
  have hy_dot_nonneg : 0 ≤ y ⬝ᵥ y := Finset.sum_nonneg fun _ _ => mul_self_nonneg _
  have hwy : 0 ≤ w ⬝ᵥ y := by
    have hinv_psd : ((subregionP G hm A)⁻¹).PosSemidef := by
      rw [← matInvSqrt_mul_self hPA]
      have h1 := Matrix.posSemidef_conjTranspose_mul_self (matInvSqrt hPA)
      rwa [Matrix.conjTranspose_eq_transpose_of_trivial, (matInvSqrt_isSymm hPA).eq] at h1
    rw [dotProduct_comm]
    exact hinv_psd.dotProduct_mulVec_nonneg y
  rcases eq_or_lt_of_le hwy with h0 | hpos
  · rw [dotProduct_comm] at h0
    rw [← h0]
    exact mul_nonneg (by positivity) hy_dot_nonneg
  · have hcs : (w ⬝ᵥ y) ^ 2 ≤ (w ⬝ᵥ w) * (y ⬝ᵥ y) := by
      have h := Finset.sum_mul_sq_le_sq_mul_sq Finset.univ w y
      simpa [dotProduct, sq] using h
    have hm2_cs : (m / 2) * (w ⬝ᵥ y) ^ 2 ≤ ((m / 2) * (w ⬝ᵥ w)) * (y ⬝ᵥ y) := by
      nlinarith
    have hm2_le : (m / 2) * (w ⬝ᵥ y) ^ 2 ≤ (w ⬝ᵥ y) * (y ⬝ᵥ y) :=
      hm2_cs.trans (mul_le_mul_of_nonneg_right hge hy_dot_nonneg)
    have hdiv : (m / 2) * (w ⬝ᵥ y) ≤ y ⬝ᵥ y := by
      nlinarith
    have hfin : w ⬝ᵥ y ≤ (2 / m) * (y ⬝ᵥ y) := by
      have hm_ne : m ≠ 0 := hm.ne'
      calc w ⬝ᵥ y = (2 / m) * ((m / 2) * (w ⬝ᵥ y)) := by field_simp [hm_ne]
        _ ≤ (2 / m) * (y ⬝ᵥ y) := mul_le_mul_of_nonneg_left hdiv (by positivity)
    rwa [dotProduct_comm] at hfin

/-- Boundary Gram matrix `W = 4 • (P_A X_A P_A) - P_A` for subregion `A`. -/
noncomputable def boundaryGram (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ}
    (hm : 0 < m) (A : Finset V) : Matrix A A ℝ :=
  (4 : ℝ) • (subregionP G hm A * subregionX G hm A * subregionP G hm A) - subregionP G hm A

lemma boundaryGram_apply (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ}
    (hm : 0 < m) (A : Finset V) (u u' : A) :
    boundaryGram G hm A u u' =
      4 * ∑ v ∈ Aᶜ, ∑ w ∈ Aᶜ,
        groundStateP G hm u.1 v * groundStateX G hm v w * groundStateP G hm w u'.1 := by
  let X := groundStateX G hm
  let P := groundStateP G hm
  have hPX : P * X = (1 / 4 : ℝ) • (1 : Matrix V V ℝ) := groundStateP_mul_groundStateX G hm
  have hXP : X * P = (1 / 4 : ℝ) • (1 : Matrix V V ℝ) := groundStateX_mul_groundStateP G hm
  have hstep1 : ∀ u w : A,
      (subregionP G hm A * subregionX G hm A) u w =
        (if u = w then (1 / 4 : ℝ) else 0) - ∑ v ∈ Aᶜ, P u.1 v * X v w.1 := by
    intro u w
    have hsub : (subregionP G hm A * subregionX G hm A) u w =
        ∑ z ∈ A, P u.1 z * X z w.1 := by
      simp only [Matrix.mul_apply, subregionP, subregionX, Matrix.submatrix_apply]
      exact Finset.sum_attach A (fun z => P u.1 z * X z w.1)
    have hfull : (P * X) u.1 w.1 =
        (∑ z ∈ A, P u.1 z * X z w.1) + ∑ v ∈ Aᶜ, P u.1 v * X v w.1 := by
      rw [Matrix.mul_apply, ← Finset.sum_add_sum_compl A]
    have hPXuw : (P * X) u.1 w.1 = if u = w then (1 / 4 : ℝ) else 0 := by
      rw [hPX]
      by_cases huw : u = w
      · subst huw; simp
      · have hne : u.1 ≠ w.1 := fun h => huw (Subtype.ext h)
        simp [huw, hne]
    rw [hsub]
    linarith
  have hstep2 : ∀ v ∈ Aᶜ,
      ∑ w ∈ A, X v w * P w u'.1 = - ∑ w ∈ Aᶜ, X v w * P w u'.1 := by
    intro v hv
    have hneq : v ≠ u'.1 := by
      intro heq
      rw [heq] at hv
      exact (Finset.mem_compl.mp hv) u'.2
    have hXPvu : (X * P) v u'.1 = 0 := by
      rw [hXP]
      simp [hneq]
    have hfull : (X * P) v u'.1 =
        (∑ w ∈ A, X v w * P w u'.1) + ∑ w ∈ Aᶜ, X v w * P w u'.1 := by
      rw [Matrix.mul_apply, ← Finset.sum_add_sum_compl A]
    linarith
  have hmul : (subregionP G hm A * subregionX G hm A * subregionP G hm A) u u' =
      (1 / 4 : ℝ) * P u.1 u'.1 +
        ∑ v ∈ Aᶜ, ∑ w ∈ Aᶜ, P u.1 v * X v w * P w u'.1 := by
    rw [Matrix.mul_apply]
    simp_rw [hstep1, subregionP, Matrix.submatrix_apply]
    simp only [sub_mul, Finset.sum_sub_distrib, ite_mul, zero_mul, Finset.sum_ite_eq,
      Finset.mem_univ, ↓reduceIte]
    have hswap : ∑ x : A, (∑ v ∈ Aᶜ, P u.1 v * X v x.1) * P x.1 u'.1 =
        ∑ v ∈ Aᶜ, P u.1 v * ∑ x : A, X v x.1 * P x.1 u'.1 := by
      simp_rw [Finset.sum_mul]
      rw [Finset.sum_comm]
      refine Finset.sum_congr rfl fun v _ => ?_
      rw [Finset.mul_sum]
      refine Finset.sum_congr rfl fun x _ => by ring
    rw [hswap]
    have hattach : ∀ v ∈ Aᶜ, (∑ x : A, X v x.1 * P x.1 u'.1) = ∑ w ∈ A, X v w * P w u'.1 :=
      fun v _ => Finset.sum_attach A (fun w => X v w * P w u'.1)
    have hneg : ∑ v ∈ Aᶜ, P u.1 v * ∑ x : A, X v x.1 * P x.1 u'.1 =
        - ∑ v ∈ Aᶜ, ∑ w ∈ Aᶜ, P u.1 v * X v w * P w u'.1 := by
      rw [← Finset.sum_neg_distrib]
      refine Finset.sum_congr rfl fun v hv => ?_
      rw [hattach v hv, hstep2 v hv, mul_neg, Finset.mul_sum]
      congr 1
      refine Finset.sum_congr rfl fun w _ => by ring
    rw [hneg]
    ring
  simp only [boundaryGram, Matrix.sub_apply, Matrix.smul_apply, smul_eq_mul, hmul]
  simp only [subregionP, Matrix.submatrix_apply]
  ring

lemma boundaryGram_isHermitian (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ}
    (hm : 0 < m) (A : Finset V) : (boundaryGram G hm A).IsHermitian := by
  unfold boundaryGram
  have hP := (subregionP_posDef G hm A).isHermitian
  have hX := (subregionX_posDef G hm A).isHermitian
  have h1 : (subregionP G hm A * subregionX G hm A * subregionP G hm A).IsHermitian := by
    rw [Matrix.IsHermitian, Matrix.conjTranspose_mul, Matrix.conjTranspose_mul, hP.eq, hX.eq,
      Matrix.mul_assoc]
  exact (h1.smul (rfl : IsSelfAdjoint (4 : ℝ))).sub hP

lemma boundaryGram_quadForm_eq (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ}
    (hm : 0 < m) (A : Finset V) (z : A → ℝ) :
    let q : V → ℝ := fun v => if v ∈ Aᶜ then ∑ u : A, groundStateP G hm u.1 v * z u else 0
    z ⬝ᵥ (boundaryGram G hm A *ᵥ z) = 4 * (q ⬝ᵥ (groundStateX G hm *ᵥ q)) := by
  intro q
  let X := groundStateX G hm
  let P := groundStateP G hm
  have hPsym : ∀ u v, P u v = P v u := fun u v => (groundStateP_isSymm G hm).apply v u
  have hRHS : q ⬝ᵥ (X *ᵥ q) =
      ∑ v ∈ Aᶜ, ∑ w ∈ Aᶜ, (∑ u : A, P u.1 v * z u) * X v w * (∑ u' : A, P w u'.1 * z u') := by
    simp only [dotProduct, mulVec]
    rw [← Finset.sum_add_sum_compl A]
    have hA1 : ∑ v ∈ A, q v * ∑ w : V, X v w * q w = 0 := by
      refine Finset.sum_eq_zero fun v hv => ?_
      have hnv : v ∉ Aᶜ := Finset.notMem_compl.mpr hv
      dsimp only [q]
      rw [ite_eq_right_iff.mpr fun hc => absurd hc hnv, zero_mul]
    rw [hA1, zero_add]
    refine Finset.sum_congr rfl fun v hv => ?_
    have hqv : q v = ∑ u : A, P u.1 v * z u := ite_eq_left_iff.mpr fun h => absurd hv h
    rw [hqv]
    rw [← Finset.sum_add_sum_compl A]
    have hA2 : ∑ w ∈ A, X v w * q w = 0 := by
      refine Finset.sum_eq_zero fun w hw => ?_
      have hnw : w ∉ Aᶜ := Finset.notMem_compl.mpr hw
      dsimp only [q]
      rw [ite_eq_right_iff.mpr fun hc => absurd hc hnw, mul_zero]
    rw [hA2, zero_add, Finset.mul_sum]
    refine Finset.sum_congr rfl fun w hw => ?_
    have hqw : q w = ∑ u' : A, P w u'.1 * z u' := by
      have h1 : q w = ∑ u' : A, P u'.1 w * z u' := ite_eq_left_iff.mpr fun h => absurd hw h
      rw [h1]
      refine Finset.sum_congr rfl fun u' _ => by rw [hPsym u'.1 w]
    rw [hqw, mul_assoc]
  rw [hRHS]
  have hswap1 :
      ∑ v ∈ Aᶜ, ∑ w ∈ Aᶜ, (∑ u : A, P u.1 v * z u) * X v w * (∑ u' : A, P w u'.1 * z u') =
        ∑ u : A, z u * ∑ u' : A, (∑ v ∈ Aᶜ, ∑ w ∈ Aᶜ, P u.1 v * X v w * P w u'.1) * z u' := by
    have ha : ∀ v ∈ Aᶜ, ∀ w ∈ Aᶜ,
        (∑ u : A, P u.1 v * z u) * X v w * (∑ u' : A, P w u'.1 * z u') =
          ∑ u : A, z u * ∑ u' : A, (P u.1 v * X v w * P w u'.1) * z u' := by
      intro v _ w _
      rw [Finset.sum_mul, Finset.sum_mul]
      refine Finset.sum_congr rfl fun u _ => ?_
      rw [Finset.mul_sum, Finset.mul_sum]
      refine Finset.sum_congr rfl fun u' _ => by ring
    calc ∑ v ∈ Aᶜ, ∑ w ∈ Aᶜ, (∑ u : A, P u.1 v * z u) * X v w * (∑ u' : A, P w u'.1 * z u')
        = ∑ v ∈ Aᶜ, ∑ w ∈ Aᶜ, ∑ u : A, z u * ∑ u' : A, (P u.1 v * X v w * P w u'.1) * z u' :=
          Finset.sum_congr rfl fun v hv => Finset.sum_congr rfl fun w hw => ha v hv w hw
      _ = ∑ v ∈ Aᶜ, ∑ u : A, z u * ∑ w ∈ Aᶜ, ∑ u' : A, (P u.1 v * X v w * P w u'.1) * z u' := by
          refine Finset.sum_congr rfl fun v _ => ?_
          rw [Finset.sum_comm]
          refine Finset.sum_congr rfl fun u _ => by rw [← Finset.mul_sum]
      _ = ∑ u : A, z u * ∑ v ∈ Aᶜ, ∑ w ∈ Aᶜ, ∑ u' : A, (P u.1 v * X v w * P w u'.1) * z u' := by
          rw [Finset.sum_comm]
          refine Finset.sum_congr rfl fun u _ => by rw [← Finset.mul_sum]
      _ = ∑ u : A, z u * ∑ u' : A, (∑ v ∈ Aᶜ, ∑ w ∈ Aᶜ, P u.1 v * X v w * P w u'.1) * z u' := by
          refine Finset.sum_congr rfl fun u _ => ?_
          congr 1
          have hswap3 :
              ∑ v ∈ Aᶜ, ∑ w ∈ Aᶜ, ∑ u' : A, (P u.1 v * X v w * P w u'.1) * z u' =
                ∑ u' : A, ∑ v ∈ Aᶜ, ∑ w ∈ Aᶜ, (P u.1 v * X v w * P w u'.1) * z u' := by
            calc ∑ v ∈ Aᶜ, ∑ w ∈ Aᶜ, ∑ u' : A, (P u.1 v * X v w * P w u'.1) * z u'
                = ∑ v ∈ Aᶜ, ∑ u' : A, ∑ w ∈ Aᶜ, (P u.1 v * X v w * P w u'.1) * z u' :=
                  Finset.sum_congr rfl fun v _ => Finset.sum_comm
              _ = ∑ u' : A, ∑ v ∈ Aᶜ, ∑ w ∈ Aᶜ, (P u.1 v * X v w * P w u'.1) * z u' :=
                  Finset.sum_comm
          rw [hswap3]
          refine Finset.sum_congr rfl fun u' _ => ?_
          rw [Finset.sum_mul]
          refine Finset.sum_congr rfl fun v _ => ?_
          rw [Finset.sum_mul]
  rw [hswap1]
  simp only [dotProduct, mulVec, boundaryGram_apply]
  rw [Finset.mul_sum]
  refine Finset.sum_congr rfl fun u _ => ?_
  rw [← mul_assoc, mul_comm 4 (z u), mul_assoc]
  congr 1
  rw [Finset.mul_sum]
  refine Finset.sum_congr rfl fun u' _ => by ring

lemma boundaryGram_posSemidef (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ}
    (hm : 0 < m) (A : Finset V) : (boundaryGram G hm A).PosSemidef := by
  refine Matrix.PosSemidef.of_dotProduct_mulVec_nonneg (boundaryGram_isHermitian G hm A) fun z => ?_
  rw [star_trivial, boundaryGram_quadForm_eq G hm A z]
  exact mul_nonneg (by norm_num) ((groundStateX_posDef G hm).posSemidef.dotProduct_mulVec_nonneg _)

lemma boundaryGram_diag_le (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ}
    (hm : 0 < m) (A : Finset V) (u : A) :
    boundaryGram G hm A u u ≤ (2 / m) * ∑ v ∈ Aᶜ, (groundStateP G hm u.1 v) ^ 2 := by
  let z : A → ℝ := Pi.single u 1
  have hdiag : z ⬝ᵥ (boundaryGram G hm A *ᵥ z) = boundaryGram G hm A u u := by
    simp [z]
  have hq := boundaryGram_quadForm_eq G hm A z
  let q : V → ℝ := fun v => if v ∈ Aᶜ then ∑ u' : A, groundStateP G hm u'.1 v * z u' else 0
  have hq_simp : q = fun v => if v ∈ Aᶜ then groundStateP G hm u.1 v else 0 := by
    ext v
    dsimp [q, z]
    split_ifs with hv
    · simp [Pi.single_apply]
    · rfl
  have hq_dot : q ⬝ᵥ q = ∑ v ∈ Aᶜ, (groundStateP G hm u.1 v) ^ 2 := by
    rw [hq_simp]
    simp only [dotProduct]
    rw [← Finset.sum_add_sum_compl A]
    have hA : ∑ v ∈ A, (if v ∈ Aᶜ then groundStateP G hm u.1 v else 0) *
        (if v ∈ Aᶜ then groundStateP G hm u.1 v else 0) = 0 := by
      refine Finset.sum_eq_zero fun v hv => by simp [Finset.notMem_compl.mpr hv]
    rw [hA, zero_add]
    refine Finset.sum_congr rfl fun v hv => ?_
    have hite : (if v ∈ Aᶜ then groundStateP G hm u.1 v else 0) = groundStateP G hm u.1 v :=
      ite_eq_left_iff.mpr fun h => absurd hv h
    rw [hite, sq]
  rw [← hdiag, hq]
  calc 4 * (q ⬝ᵥ (groundStateX G hm *ᵥ q))
      ≤ 4 * ((1 / (2 * m)) * (q ⬝ᵥ q)) :=
        mul_le_mul_of_nonneg_left (groundStateX_quadForm_le G hm q) (by norm_num)
    _ = (2 / m) * ∑ v ∈ Aᶜ, (groundStateP G hm u.1 v) ^ 2 := by
        rw [hq_dot]; ring

/-- Squared symplectic spectrum matrix `S_A = 4 • (P_A^{1/2} X_A P_A^{1/2})` for subregion `A`. -/
noncomputable def symplecticSq (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ}
    (hm : 0 < m) (A : Finset V) : Matrix A A ℝ :=
  (4 : ℝ) • (matSqrt (subregionP_posDef G hm A) * subregionX G hm A *
    matSqrt (subregionP_posDef G hm A))

theorem symplecticSq_isHermitian (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ}
    (hm : 0 < m) (A : Finset V) : (symplecticSq G hm A).IsHermitian := by
  unfold symplecticSq
  have hP := matSqrt_isHermitian (subregionP_posDef G hm A)
  have hX := (subregionX_posDef G hm A).isHermitian
  have h1 : (matSqrt (subregionP_posDef G hm A) * subregionX G hm A *
      matSqrt (subregionP_posDef G hm A)).IsHermitian := by
    rw [Matrix.IsHermitian, Matrix.conjTranspose_mul, Matrix.conjTranspose_mul, hP.eq, hX.eq,
      Matrix.mul_assoc]
  exact h1.smul (rfl : IsSelfAdjoint (4 : ℝ))

theorem symplecticSq_isSymm (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ}
    (hm : 0 < m) (A : Finset V) : (symplecticSq G hm A).IsSymm :=
  symplecticSq_isHermitian G hm A

lemma symplecticSq_sub_one_eq (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ}
    (hm : 0 < m) (A : Finset V) :
    symplecticSq G hm A - 1 =
      matInvSqrt (subregionP_posDef G hm A) * boundaryGram G hm A *
        matInvSqrt (subregionP_posDef G hm A) := by
  let hPA := subregionP_posDef G hm A
  let P2 := matSqrt hPA
  let P2i := matInvSqrt hPA
  have hP_eq : subregionP G hm A = P2 * P2 := (matSqrt_mul_self hPA).symm
  have hL : P2i * P2 = 1 := matInvSqrt_mul_matSqrt hPA
  have hR : P2 * P2i = 1 := matSqrt_mul_matInvSqrt hPA
  unfold boundaryGram symplecticSq
  rw [Matrix.mul_sub, Matrix.sub_mul, Matrix.mul_smul, Matrix.smul_mul]
  have hterm1 : P2i * (subregionP G hm A * subregionX G hm A * subregionP G hm A) * P2i =
      P2 * subregionX G hm A * P2 := by
    rw [hP_eq]
    calc P2i * ((P2 * P2) * subregionX G hm A * (P2 * P2)) * P2i
        = (P2i * P2) * P2 * subregionX G hm A * P2 * (P2 * P2i) := by
          simp only [Matrix.mul_assoc]
      _ = P2 * subregionX G hm A * P2 := by
          rw [hL, hR, Matrix.one_mul, Matrix.mul_one]
  have hterm2 : P2i * subregionP G hm A * P2i = 1 := by
    rw [hP_eq]
    calc P2i * (P2 * P2) * P2i = (P2i * P2) * (P2 * P2i) := by simp only [Matrix.mul_assoc]
      _ = 1 := by rw [hL, hR, Matrix.mul_one]
  rw [hterm1, hterm2]

theorem symplecticSq_sub_one_posSemidef (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ}
    (hm : 0 < m) (A : Finset V) :
    (symplecticSq G hm A - 1).PosSemidef := by
  rw [symplecticSq_sub_one_eq G hm A]
  have hW := boundaryGram_posSemidef G hm A
  have hP2i := matInvSqrt_isHermitian (subregionP_posDef G hm A)
  have hP2i_sym : (matInvSqrt (subregionP_posDef G hm A))ᵀ = matInvSqrt (subregionP_posDef G hm A) :=
    matInvSqrt_isSymm (subregionP_posDef G hm A)
  refine Matrix.PosSemidef.of_dotProduct_mulVec_nonneg ?_ fun z => ?_
  · rw [Matrix.IsHermitian, Matrix.conjTranspose_mul, Matrix.conjTranspose_mul,
      hP2i.eq, hW.isHermitian.eq, Matrix.mul_assoc]
  · rw [star_trivial]
    have hmul : z ⬝ᵥ ((matInvSqrt (subregionP_posDef G hm A) * boundaryGram G hm A *
        matInvSqrt (subregionP_posDef G hm A)) *ᵥ z) =
        (matInvSqrt (subregionP_posDef G hm A) *ᵥ z) ⬝ᵥ
          (boundaryGram G hm A *ᵥ (matInvSqrt (subregionP_posDef G hm A) *ᵥ z)) := by
      rw [Matrix.mul_assoc, ← mulVec_mulVec, ← mulVec_mulVec, dotProduct_mulVec]
      congr 1
      rw [← vecMul_transpose, hP2i_sym]
    rw [hmul]
    have hres := hW.dotProduct_mulVec_nonneg (matInvSqrt (subregionP_posDef G hm A) *ᵥ z)
    rwa [star_trivial] at hres

theorem one_le_symplecticSq (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ}
    (hm : 0 < m) (A : Finset V) :
    (1 : Matrix A A ℝ) ≤ symplecticSq G hm A :=
  (Matrix.le_iff).mpr (symplecticSq_sub_one_posSemidef G hm A)

theorem one_le_symplecticSq_eigenvalues (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ}
    (hm : 0 < m) (A : Finset V) (k : A) :
    1 ≤ (symplecticSq_isHermitian G hm A).eigenvalues k := by
  let hS := symplecticSq_isHermitian G hm A
  let v := hS.eigenvectorBasis k
  have heig := hS.eigenvalues_eq k
  have hnorm : v.ofLp ⬝ᵥ v.ofLp = 1 := by
    have h := hS.eigenvectorBasis.orthonormal.1 k
    rw [EuclideanSpace.norm_eq, Real.sqrt_eq_one] at h
    simpa [dotProduct, sq] using h
  have hpsd := (symplecticSq_sub_one_posSemidef G hm A).dotProduct_mulVec_nonneg v.ofLp
  simp only [sub_mulVec, one_mulVec, dotProduct_sub, star_trivial] at hpsd
  simp only [star_trivial, RCLike.re_to_real] at heig
  have h1 : 1 ≤ v.ofLp ⬝ᵥ (symplecticSq G hm A *ᵥ v.ofLp) := by linarith
  rw [heig]
  exact h1

theorem symplecticSq_posDef (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ}
    (hm : 0 < m) (A : Finset V) : (symplecticSq G hm A).PosDef := by
  rw [(symplecticSq_isHermitian G hm A).posDef_iff_eigenvalues_pos]
  intro k
  linarith [one_le_symplecticSq_eigenvalues G hm A k]

/-- Gaussian von Neumann entanglement entropy of subregion `A` in the massive lattice vacuum. -/
noncomputable def subregionEntropy (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ}
    (hm : 0 < m) (A : Finset V) : ℝ :=
  ∑ k : A, bosonicEntropy (Real.sqrt ((symplecticSq_isHermitian G hm A).eigenvalues k) / 2)

theorem subregionEntropy_nonneg (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ}
    (hm : 0 < m) (A : Finset V) : 0 ≤ subregionEntropy G hm A := by
  refine Finset.sum_nonneg fun k _ => bosonicEntropy_nonneg ?_
  have h1 : 1 ≤ Real.sqrt ((symplecticSq_isHermitian G hm A).eigenvalues k) := by
    simpa using Real.sqrt_le_sqrt (one_le_symplecticSq_eigenvalues G hm A k)
  linarith

lemma sum_sqrt_eigenvalues_sub_one_eq (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ}
    (hm : 0 < m) (A : Finset V) :
    ∑ k : A, Real.sqrt ((symplecticSq_isHermitian G hm A).eigenvalues k - 1) =
      ∑ k : A, Real.sqrt ((symplecticSq_sub_one_posSemidef G hm A).isHermitian.eigenvalues k) := by
  let hS := symplecticSq_isHermitian G hm A
  let Z : Matrix A A ℝ := symplecticSq G hm A - 1
  have hZ := symplecticSq_sub_one_posSemidef G hm A
  let U : Matrix A A ℝ := hS.eigenvectorUnitary
  have hUUT : U * Uᵀ = 1 := by
    have h := Unitary.coe_mul_star_self hS.eigenvectorUnitary
    simpa [U, star_eq_conjTranspose, conjTranspose_eq_transpose_of_trivial] using h
  have hUTU : Uᵀ * U = 1 := by
    have h := Unitary.coe_star_mul_self hS.eigenvectorUnitary
    simpa [U, star_eq_conjTranspose, conjTranspose_eq_transpose_of_trivial] using h
  have hZ_diag : Z = U * Matrix.diagonal (fun k => hS.eigenvalues k - 1) * Uᵀ := by
    have hspec : symplecticSq G hm A = U * Matrix.diagonal hS.eigenvalues * Uᵀ := by
      simpa [U, Unitary.conjStarAlgAut_apply, RCLike.ofReal_real_eq_id, star_eq_conjTranspose,
        conjTranspose_eq_transpose_of_trivial] using hS.spectral_theorem
    have h1 : (1 : Matrix A A ℝ) = U * Matrix.diagonal (fun _ => 1) * Uᵀ := by
      simp [hUUT]
    change symplecticSq G hm A - 1 = _
    conv_lhs => rw [hspec, h1]
    rw [← Matrix.sub_mul, ← Matrix.mul_sub]
    congr 2; ext i j; by_cases hij : i = j <;> simp [hij]
  have hchar : Z.charpoly =
      (Matrix.diagonal (fun k => hS.eigenvalues k - 1)).charpoly := by
    rw [hZ_diag, Matrix.charpoly_mul_comm, ← Matrix.mul_assoc, hUTU, Matrix.one_mul]
  have hroots : Z.charpoly.roots =
      Multiset.map (fun k => hS.eigenvalues k - 1) Finset.univ.val := by
    rw [hchar, Matrix.charpoly_diagonal, Polynomial.roots_prod]
    · simp [-map_sub, Polynomial.roots_X_sub_C]
    · rw [Finset.prod_ne_zero_iff]
      intro k _
      exact Polynomial.X_sub_C_ne_zero _
  have hroots' : Z.charpoly.roots =
      Multiset.map hZ.isHermitian.eigenvalues Finset.univ.val := by
    simpa [RCLike.ofReal_real_eq_id] using hZ.isHermitian.roots_charpoly_eq_eigenvalues
  have hmult : Multiset.map (fun k => hS.eigenvalues k - 1) Finset.univ.val =
      Multiset.map hZ.isHermitian.eigenvalues Finset.univ.val :=
    hroots.symm.trans hroots'
  have hsqrt_mult := congrArg (fun ms : Multiset ℝ => (ms.map Real.sqrt).sum) hmult
  simp only [Multiset.map_map, Function.comp_def] at hsqrt_mult
  exact hsqrt_mult

lemma subregionEntropy_le_boundary_sum_P (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ}
    (hm : 0 < m) (A : Finset V) :
    subregionEntropy G hm A ≤
      (4 / m) * ∑ u ∈ A, Real.sqrt (∑ v ∈ Aᶜ, (groundStateP G hm u v) ^ 2) := by
  let hS := symplecticSq_isHermitian G hm A
  let hZ := symplecticSq_sub_one_posSemidef G hm A
  let hW := boundaryGram_posSemidef G hm A
  let hPA := subregionP_posDef G hm A
  have hstep1 : subregionEntropy G hm A ≤
      2 * ∑ k : A, Real.sqrt (hS.eigenvalues k - 1) := by
    rw [subregionEntropy, Finset.mul_sum]
    refine Finset.sum_le_sum fun k _ => ?_
    have hk1 : 1 ≤ hS.eigenvalues k := one_le_symplecticSq_eigenvalues G hm A k
    have hx_ge : (1 / 2 : ℝ) ≤ Real.sqrt (hS.eigenvalues k) / 2 := by
      have hsq : 1 ≤ Real.sqrt (hS.eigenvalues k) := by simpa using Real.sqrt_le_sqrt hk1
      linarith
    have hbos := bosonicEntropy_le_four_sqrt hx_ge
    have hsq_eq : (Real.sqrt (hS.eigenvalues k) / 2) ^ 2 - 1 / 4 = (hS.eigenvalues k - 1) / 4 := by
      rw [div_pow, Real.sq_sqrt (by linarith)]
      ring
    rw [hsq_eq, Real.sqrt_div (by linarith), show Real.sqrt 4 = 2 by norm_num] at hbos
    linarith
  let M : Matrix A A ℝ := matSqrtPSD hW * matInvSqrt hPA
  let B : Matrix A A ℝ := M * Mᵀ
  have hMTM : Mᵀ * M = symplecticSq G hm A - 1 := by
    have hW_sym : (matSqrtPSD hW)ᵀ = matSqrtPSD hW := matSqrtPSD_isSymm hW
    have hPA_sym : (matInvSqrt hPA)ᵀ = matInvSqrt hPA := matInvSqrt_isSymm hPA
    rw [symplecticSq_sub_one_eq G hm A]
    dsimp only [M]
    rw [Matrix.transpose_mul, hW_sym, hPA_sym]
    calc matInvSqrt hPA * matSqrtPSD hW * (matSqrtPSD hW * matInvSqrt hPA)
        = matInvSqrt hPA * (matSqrtPSD hW * matSqrtPSD hW) * matInvSqrt hPA := by
          simp only [Matrix.mul_assoc]
      _ = matInvSqrt hPA * boundaryGram G hm A * matInvSqrt hPA := by
          rw [matSqrtPSD_mul_self hW]
  have hB_eq : B = matSqrtPSD hW * (subregionP G hm A)⁻¹ * matSqrtPSD hW := by
    have hPA_sym : (matInvSqrt hPA)ᵀ = matInvSqrt hPA := matInvSqrt_isSymm hPA
    dsimp only [B, M]
    rw [Matrix.transpose_mul, hPA_sym, (matSqrtPSD_isSymm hW)]
    calc matSqrtPSD hW * matInvSqrt hPA * (matInvSqrt hPA * matSqrtPSD hW)
        = matSqrtPSD hW * (matInvSqrt hPA * matInvSqrt hPA) * matSqrtPSD hW := by
          simp only [Matrix.mul_assoc]
      _ = matSqrtPSD hW * (subregionP G hm A)⁻¹ * matSqrtPSD hW := by
          rw [matInvSqrt_mul_self hPA]
  have hB_psd : B.PosSemidef := by
    dsimp only [B]
    simpa [Matrix.conjTranspose_eq_transpose_of_trivial] using
      Matrix.posSemidef_self_mul_conjTranspose M
  have hchar_Z_B : (symplecticSq G hm A - 1).charpoly = B.charpoly := by
    rw [← hMTM]
    exact Matrix.charpoly_mul_comm Mᵀ M
  have heigs_Z_B : ∑ k : A, Real.sqrt (hZ.isHermitian.eigenvalues k) =
      ∑ k : A, Real.sqrt (hB_psd.isHermitian.eigenvalues k) := by
    have heq := (Matrix.IsHermitian.eigenvalues_eq_eigenvalues_iff hZ.isHermitian
      hB_psd.isHermitian).mpr hchar_Z_B
    simp_rw [heq]
  let C : Matrix A A ℝ := (2 / m) • boundaryGram G hm A
  have hC_herm : C.IsHermitian := (boundaryGram_isHermitian G hm A).smul (rfl : IsSelfAdjoint (2 / m))
  have hC_psd : C.PosSemidef := hW.smul (by positivity)
  have hBC : (C - B).PosSemidef := by
    refine Matrix.PosSemidef.of_dotProduct_mulVec_nonneg (hC_herm.sub hB_psd.isHermitian) fun z => ?_
    rw [star_trivial, sub_mulVec, dotProduct_sub]
    let y : A → ℝ := matSqrtPSD hW *ᵥ z
    have hW_sym : (matSqrtPSD hW)ᵀ = matSqrtPSD hW := matSqrtPSD_isSymm hW
    have hyC : z ⬝ᵥ (C *ᵥ z) = (2 / m) * (y ⬝ᵥ y) := by
      dsimp only [C, y]
      rw [smul_mulVec, dotProduct_smul, smul_eq_mul]
      congr 1
      have hW_eq : boundaryGram G hm A = matSqrtPSD hW * matSqrtPSD hW :=
        (matSqrtPSD_mul_self hW).symm
      conv_lhs => enter [2, 1]; rw [hW_eq]
      rw [← mulVec_mulVec, dotProduct_mulVec]
      congr 1
      rw [← vecMul_transpose, hW_sym]
    have hyB : z ⬝ᵥ (B *ᵥ z) = y ⬝ᵥ ((subregionP G hm A)⁻¹ *ᵥ y) := by
      rw [hB_eq]
      dsimp only [y]
      rw [Matrix.mul_assoc, ← mulVec_mulVec, ← mulVec_mulVec, dotProduct_mulVec]
      congr 1
      rw [← vecMul_transpose, hW_sym]
    rw [hyC, hyB]
    linarith [subregionP_inv_quadForm_le G hm A y]
  have hmono : ∑ k : A, Real.sqrt (hB_psd.isHermitian.eigenvalues k) ≤
      ∑ k : A, Real.sqrt (hC_psd.isHermitian.eigenvalues k) :=
    sum_sqrt_eigenvalues_mono hB_psd hC_herm hBC
  have hdiag : ∑ k : A, Real.sqrt (hC_psd.isHermitian.eigenvalues k) ≤
      ∑ u : A, Real.sqrt (C u u) :=
    sum_sqrt_eigenvalues_le_sum_sqrt_diag hC_psd
  have hC_diag : ∀ u : A,
      Real.sqrt (C u u) ≤ (2 / m) * Real.sqrt (∑ v ∈ Aᶜ, (groundStateP G hm u.1 v) ^ 2) := by
    intro u
    have hbd := boundaryGram_diag_le G hm A u
    have hC_le : C u u ≤ (4 / m ^ 2) * ∑ v ∈ Aᶜ, (groundStateP G hm u.1 v) ^ 2 := by
      dsimp only [C]
      rw [Matrix.smul_apply, smul_eq_mul]
      calc (2 / m) * boundaryGram G hm A u u
          ≤ (2 / m) * ((2 / m) * ∑ v ∈ Aᶜ, (groundStateP G hm u.1 v) ^ 2) :=
            mul_le_mul_of_nonneg_left hbd (by positivity)
        _ = (4 / m ^ 2) * ∑ v ∈ Aᶜ, (groundStateP G hm u.1 v) ^ 2 := by ring
    calc Real.sqrt (C u u)
        ≤ Real.sqrt ((4 / m ^ 2) * ∑ v ∈ Aᶜ, (groundStateP G hm u.1 v) ^ 2) :=
          Real.sqrt_le_sqrt hC_le
      _ = Real.sqrt (4 / m ^ 2) * Real.sqrt (∑ v ∈ Aᶜ, (groundStateP G hm u.1 v) ^ 2) :=
          Real.sqrt_mul (by positivity) _
      _ = (2 / m) * Real.sqrt (∑ v ∈ Aᶜ, (groundStateP G hm u.1 v) ^ 2) := by
          congr 1
          rw [show (4 / m ^ 2 : ℝ) = (2 / m) ^ 2 by ring, Real.sqrt_sq (by positivity)]
  have hsum_diag : ∑ u : A, Real.sqrt (C u u) ≤
      (2 / m) * ∑ u ∈ A, Real.sqrt (∑ v ∈ Aᶜ, (groundStateP G hm u v) ^ 2) := by
    calc ∑ u : A, Real.sqrt (C u u)
        ≤ ∑ u : A, (2 / m) * Real.sqrt (∑ v ∈ Aᶜ, (groundStateP G hm u.1 v) ^ 2) :=
          Finset.sum_le_sum fun u _ => hC_diag u
      _ = (2 / m) * ∑ u : A, Real.sqrt (∑ v ∈ Aᶜ, (groundStateP G hm u.1 v) ^ 2) := by
          rw [← Finset.mul_sum]
      _ = (2 / m) * ∑ u ∈ A, Real.sqrt (∑ v ∈ Aᶜ, (groundStateP G hm u v) ^ 2) := by
          congr 1
          exact Finset.sum_attach A (fun u => Real.sqrt (∑ v ∈ Aᶜ, (groundStateP G hm u v) ^ 2))
  calc subregionEntropy G hm A
      ≤ 2 * ∑ k : A, Real.sqrt (hS.eigenvalues k - 1) := hstep1
    _ = 2 * ∑ k : A, Real.sqrt (hZ.isHermitian.eigenvalues k) := by
        rw [sum_sqrt_eigenvalues_sub_one_eq G hm A]
    _ = 2 * ∑ k : A, Real.sqrt (hB_psd.isHermitian.eigenvalues k) := by rw [heigs_Z_B]
    _ ≤ 2 * ∑ k : A, Real.sqrt (hC_psd.isHermitian.eigenvalues k) := by gcongr
    _ ≤ 2 * ∑ u : A, Real.sqrt (C u u) := by gcongr
    _ ≤ 2 * ((2 / m) * ∑ u ∈ A, Real.sqrt (∑ v ∈ Aᶜ, (groundStateP G hm u v) ^ 2)) := by gcongr
    _ = (4 / m) * ∑ u ∈ A, Real.sqrt (∑ v ∈ Aᶜ, (groundStateP G hm u v) ^ 2) := by ring

/-- Boundary entanglement bound in terms of the position/momentum ground-state covariances
`X` and `P` across the cut `A × Aᶜ`. -/
theorem subregionEntropy_le_boundary_sum (G : SimpleGraph V) [DecidableRel G.Adj] {m : ℝ}
    (hm : 0 < m) (A : Finset V) :
    subregionEntropy G hm A ≤
      (4 / m) * ∑ u ∈ A, Real.sqrt (∑ v ∈ Aᶜ,
        ((groundStateX G hm u v) ^ 2 + (groundStateP G hm u v) ^ 2)) := by
  refine (subregionEntropy_le_boundary_sum_P G hm A).trans ?_
  refine mul_le_mul_of_nonneg_left (Finset.sum_le_sum fun u _ => Real.sqrt_le_sqrt ?_) (by positivity)
  refine Finset.sum_le_sum fun v _ => ?_
  linarith [sq_nonneg (groundStateX G hm u v)]

/-- Exponential-decay boundary bound for any finite connected bounded-degree graph `G`. -/
theorem subregionEntropy_le_exp_boundary_sum (G : SimpleGraph V) [DecidableRel G.Adj]
    {Δ m : ℝ} (hΔ : 0 < Δ) (hm : 0 < m) (hdeg : ∀ v, (G.degree v : ℝ) ≤ Δ)
    (hconn : G.Connected) (A : Finset V) :
    subregionEntropy G hm A ≤
      ((4 / m) * Real.sqrt ((1 / (2 * m)) ^ 2 + (m ^ 2 + Δ))) *
        ∑ u ∈ A, Real.sqrt (∑ v ∈ Aᶜ, (Δ / (m ^ 2 + Δ)) ^ (2 * G.dist u v)) := by
  let ρ : ℝ := Δ / (m ^ 2 + Δ)
  have hpt : ∀ u ∈ A,
      Real.sqrt (∑ v ∈ Aᶜ, ((groundStateX G hm u v) ^ 2 + (groundStateP G hm u v) ^ 2)) ≤
        Real.sqrt ((1 / (2 * m)) ^ 2 + (m ^ 2 + Δ)) *
          Real.sqrt (∑ v ∈ Aᶜ, ρ ^ (2 * G.dist u v)) := by
    intro u _
    have hsum_le : ∑ v ∈ Aᶜ, ((groundStateX G hm u v) ^ 2 + (groundStateP G hm u v) ^ 2) ≤
        ((1 / (2 * m)) ^ 2 + (m ^ 2 + Δ)) * ∑ v ∈ Aᶜ, ρ ^ (2 * G.dist u v) := by
      rw [Finset.mul_sum]
      refine Finset.sum_le_sum fun v _ => ?_
      have hX_bd : |groundStateX G hm u v| ≤ (1 / (2 * m)) * ρ ^ G.dist u v := by
        have h := lattice_invSqrt_exp_decay G hΔ hm hdeg (hconn u v)
        simp only [groundStateX, Matrix.smul_apply, smul_eq_mul, abs_mul,
          abs_of_nonneg (by norm_num : (0 : ℝ) ≤ 1 / 2)]
        calc (1 / 2 : ℝ) * |(matInvSqrt (massivePrecision_posDef G hm)) u v|
            ≤ (1 / 2 : ℝ) * ((1 / m) * ρ ^ G.dist u v) := by gcongr
          _ = (1 / (2 * m)) * ρ ^ G.dist u v := by ring
      have hP_bd : |groundStateP G hm u v| ≤ Real.sqrt (m ^ 2 + Δ) * ρ ^ G.dist u v := by
        have h := lattice_sqrt_exp_decay G hΔ hm hdeg (hconn u v)
        simp only [groundStateP, Matrix.smul_apply, smul_eq_mul, abs_mul,
          abs_of_nonneg (by norm_num : (0 : ℝ) ≤ 1 / 2)]
        calc (1 / 2 : ℝ) * |(matSqrt (massivePrecision_posDef G hm)) u v|
            ≤ (1 / 2 : ℝ) * ((2 * Real.sqrt (m ^ 2 + Δ)) * ρ ^ G.dist u v) := by gcongr
          _ = Real.sqrt (m ^ 2 + Δ) * ρ ^ G.dist u v := by ring
      have hX2 : (groundStateX G hm u v) ^ 2 ≤ (1 / (2 * m)) ^ 2 * ρ ^ (2 * G.dist u v) := by
        rw [← sq_abs (groundStateX G hm u v)]
        calc |groundStateX G hm u v| ^ 2
            ≤ ((1 / (2 * m)) * ρ ^ G.dist u v) ^ 2 :=
              pow_le_pow_left₀ (abs_nonneg _) hX_bd 2
          _ = (1 / (2 * m)) ^ 2 * ρ ^ (2 * G.dist u v) := by rw [mul_pow, ← pow_mul, mul_comm _ 2]
      have hP2 : (groundStateP G hm u v) ^ 2 ≤ (m ^ 2 + Δ) * ρ ^ (2 * G.dist u v) := by
        rw [← sq_abs (groundStateP G hm u v)]
        calc |groundStateP G hm u v| ^ 2
            ≤ (Real.sqrt (m ^ 2 + Δ) * ρ ^ G.dist u v) ^ 2 :=
              pow_le_pow_left₀ (abs_nonneg _) hP_bd 2
          _ = (m ^ 2 + Δ) * ρ ^ (2 * G.dist u v) := by
              rw [mul_pow, Real.sq_sqrt (by positivity), ← pow_mul, mul_comm _ 2]
      linarith
    calc Real.sqrt (∑ v ∈ Aᶜ, ((groundStateX G hm u v) ^ 2 + (groundStateP G hm u v) ^ 2))
        ≤ Real.sqrt (((1 / (2 * m)) ^ 2 + (m ^ 2 + Δ)) * ∑ v ∈ Aᶜ, ρ ^ (2 * G.dist u v)) :=
          Real.sqrt_le_sqrt hsum_le
      _ = Real.sqrt ((1 / (2 * m)) ^ 2 + (m ^ 2 + Δ)) *
            Real.sqrt (∑ v ∈ Aᶜ, ρ ^ (2 * G.dist u v)) :=
          Real.sqrt_mul (by positivity) _
  calc subregionEntropy G hm A
      ≤ (4 / m) * ∑ u ∈ A, Real.sqrt (∑ v ∈ Aᶜ,
          ((groundStateX G hm u v) ^ 2 + (groundStateP G hm u v) ^ 2)) :=
        subregionEntropy_le_boundary_sum G hm A
    _ ≤ (4 / m) * ∑ u ∈ A, (Real.sqrt ((1 / (2 * m)) ^ 2 + (m ^ 2 + Δ)) *
          Real.sqrt (∑ v ∈ Aᶜ, ρ ^ (2 * G.dist u v))) :=
        mul_le_mul_of_nonneg_left (Finset.sum_le_sum hpt) (by positivity)
    _ = ((4 / m) * Real.sqrt ((1 / (2 * m)) ^ 2 + (m ^ 2 + Δ))) *
          ∑ u ∈ A, Real.sqrt (∑ v ∈ Aᶜ, (Δ / (m ^ 2 + Δ)) ^ (2 * G.dist u v)) := by
        rw [← Finset.mul_sum]; ring

end SubregionEntropy

section ChainAreaLaw

/-- 1D finite path graph on `Fin N` where `i ~ j` iff `|i - j| = 1`. -/
def pathGraph (N : ℕ) : SimpleGraph (Fin N) where
  Adj i j := i.val + 1 = j.val ∨ j.val + 1 = i.val
  symm := ⟨fun _ _ h => h.symm⟩
  loopless := ⟨fun i h => by rcases h with h | h <;> omega⟩

instance (N : ℕ) : DecidableRel (pathGraph N).Adj :=
  fun i j => inferInstanceAs (Decidable (i.val + 1 = j.val ∨ j.val + 1 = i.val))

theorem pathGraph_degree_le_two (N : ℕ) (i : Fin N) :
    ((pathGraph N).degree i : ℝ) ≤ 2 := by
  have hcard : (pathGraph N).degree i ≤ 2 := by
    rw [SimpleGraph.degree, ← Fintype.card_bool]
    refine Finset.card_le_card_of_injOn (fun j : Fin N => decide (i.val + 1 = j.val))
      (fun _ _ => Finset.mem_univ _) ?_
    intro j₁ hj₁ j₂ hj₂ hdec
    rw [Finset.mem_coe, SimpleGraph.mem_neighborFinset] at hj₁ hj₂
    change i.val + 1 = j₁.val ∨ j₁.val + 1 = i.val at hj₁
    change i.val + 1 = j₂.val ∨ j₂.val + 1 = i.val at hj₂
    rcases hj₁ with h₁ | h₁ <;> rcases hj₂ with h₂ | h₂
    · exact Fin.ext (by omega)
    · have ht : decide (i.val + 1 = j₁.val) = true := decide_eq_true h₁
      have hf : i.val + 1 = j₂.val := decide_eq_true_eq.mp (hdec.symm.trans ht)
      omega
    · have ht : decide (i.val + 1 = j₂.val) = true := decide_eq_true h₂
      have hf : i.val + 1 = j₁.val := decide_eq_true_eq.mp (hdec.trans ht)
      omega
    · exact Fin.ext (by omega)
  exact_mod_cast hcard

lemma pathGraph_reachable_zero (N : ℕ) (hN : 0 < N) :
    ∀ (k : ℕ) (i : Fin N), i.val = k → (pathGraph N).Reachable ⟨0, hN⟩ i
  | 0, i, hi => by
    have : i = ⟨0, hN⟩ := Fin.ext hi
    subst this
    exact SimpleGraph.Reachable.refl _
  | k + 1, i, hi => by
    let i' : Fin N := ⟨k, by omega⟩
    have ih := pathGraph_reachable_zero N hN k i' rfl
    have hadj : (pathGraph N).Adj i' i := Or.inl (by simp [i', hi])
    exact ih.trans hadj.reachable

lemma pathGraph_reachable (N : ℕ) (u v : Fin N) : (pathGraph N).Reachable u v := by
  have hN : 0 < N := lt_of_le_of_lt (Nat.zero_le u.val) u.isLt
  exact (pathGraph_reachable_zero N hN u.val u rfl).symm.trans
    (pathGraph_reachable_zero N hN v.val v rfl)

theorem pathGraph_connected (N : ℕ) (hN : 0 < N) : (pathGraph N).Connected where
  preconnected := pathGraph_reachable N
  nonempty := ⟨⟨0, hN⟩⟩

lemma pathGraph_walk_val_le {N : ℕ} :
    ∀ {u v : Fin N} (p : (pathGraph N).Walk u v), v.val ≤ u.val + p.length
  | u, _, .nil => by simp
  | u, v, .cons (v := w) hadj q => by
    have ih := pathGraph_walk_val_le q
    have hadj' : u.val + 1 = w.val ∨ w.val + 1 = u.val := hadj
    have hlen : (SimpleGraph.Walk.cons hadj q).length = q.length + 1 := rfl
    omega

lemma pathGraph_dist_ge {N : ℕ} {u v : Fin N} (huv : u.val ≤ v.val) :
    v.val - u.val ≤ (pathGraph N).dist u v := by
  obtain ⟨p, hp⟩ := (pathGraph_reachable N u v).exists_walk_length_eq_dist
  have h := pathGraph_walk_val_le p
  rw [hp] at h
  omega

/-- Explicit `N`- and `L`-independent area-law upper bound `C_area m` for a 1D massive chain. -/
noncomputable def chainAreaBound (m : ℝ) : ℝ :=
  (4 / m) * Real.sqrt ((1 / (2 * m)) ^ 2 + (m ^ 2 + 2)) *
    Real.sqrt (1 / (1 - (2 / (m ^ 2 + 2)) ^ 2)) *
    ((2 / (m ^ 2 + 2)) / (1 - 2 / (m ^ 2 + 2)))

lemma chainAreaBound_nonneg {m : ℝ} (hm : 0 < m) : 0 ≤ chainAreaBound m := by
  unfold chainAreaBound
  have hρ_lt : 2 / (m ^ 2 + 2) < 1 := by
    rw [div_lt_one (by positivity)]
    linarith [sq_pos_of_pos hm]
  have h1mρ : 0 < 1 - 2 / (m ^ 2 + 2) := sub_pos.mpr hρ_lt
  positivity

/-- Size-independent 1D entanglement area law: for ANY chain length `N` and prefix cut
`A = {i : Fin N | i < L}`, the subregion entropy is bounded solely by `chainAreaBound m`,
strictly independent of both `N` and `L`. -/
theorem chain_entanglement_area_law (N L : ℕ) {m : ℝ} (hm : 0 < m) :
    subregionEntropy (pathGraph N) hm (Finset.univ.filter (fun i : Fin N => i.val < L)) ≤
      chainAreaBound m := by
  let A : Finset (Fin N) := Finset.univ.filter (fun i : Fin N => i.val < L)
  rcases Nat.eq_zero_or_pos N with rfl | hN
  · have hA : A = ∅ := Finset.eq_empty_of_forall_notMem fun i => Fin.elim0 i
    change subregionEntropy (pathGraph 0) hm A ≤ chainAreaBound m
    rw [hA]
    simp [subregionEntropy, chainAreaBound_nonneg hm]
  · let ρ : ℝ := 2 / (m ^ 2 + 2)
    have hρ_nonneg : 0 ≤ ρ := by positivity
    have hρ_lt : ρ < 1 := by
      rw [div_lt_one (by positivity)]
      linarith [sq_pos_of_pos hm]
    have hρ2_nonneg : 0 ≤ ρ ^ 2 := sq_nonneg _
    have hρ2_lt : ρ ^ 2 < 1 := by nlinarith
    have hbd := subregionEntropy_le_exp_boundary_sum (pathGraph N)
      (by norm_num : (0 : ℝ) < 2) hm (pathGraph_degree_le_two N) (pathGraph_connected N hN) A
    refine hbd.trans ?_
    have hcompl_bound : ∀ u ∈ A,
        ∑ v ∈ Aᶜ, ρ ^ (2 * (pathGraph N).dist u v) ≤
          (1 / (1 - ρ ^ 2)) * ρ ^ (2 * (L - 1 - u.val) + 2) := by
      intro u hu
      have huL : u.val < L := (Finset.mem_filter.mp hu).2
      have hterm : ∀ v ∈ Aᶜ,
          ρ ^ (2 * (pathGraph N).dist u v) ≤
            ρ ^ (2 * (L - 1 - u.val) + 2) * (ρ ^ 2) ^ (v.val - L) := by
        intro v hv
        have hv_not : ¬ v.val < L := by
          intro hlt
          exact (Finset.mem_compl.mp hv) (Finset.mem_filter.mpr ⟨Finset.mem_univ v, hlt⟩)
        have hLv : L ≤ v.val := Nat.le_of_not_lt hv_not
        have huv : u.val ≤ v.val := le_trans huL.le hLv
        have hdist : (L - 1 - u.val) + (v.val - L) + 1 ≤ (pathGraph N).dist u v := by
          have h1 : v.val - u.val = (L - 1 - u.val) + (v.val - L) + 1 := by omega
          rw [← h1]
          exact pathGraph_dist_ge huv
        calc ρ ^ (2 * (pathGraph N).dist u v)
            ≤ ρ ^ (2 * ((L - 1 - u.val) + (v.val - L) + 1)) :=
              pow_le_pow_of_le_one hρ_nonneg hρ_lt.le (by omega)
          _ = ρ ^ (2 * (L - 1 - u.val) + 2) * (ρ ^ 2) ^ (v.val - L) := by
              rw [show 2 * ((L - 1 - u.val) + (v.val - L) + 1) =
                (2 * (L - 1 - u.val) + 2) + 2 * (v.val - L) by ring, pow_add, pow_mul]
      have hinj : Set.InjOn (fun v : Fin N => v.val - L) (Aᶜ : Finset (Fin N)) := by
        intro v₁ hv₁ v₂ hv₂ heq
        dsimp only at heq
        have h1 : L ≤ v₁.val := by
          have := Finset.mem_compl.mp hv₁
          simp only [A, Finset.mem_filter, Finset.mem_univ, true_and, not_lt] at this
          exact this
        have h2 : L ≤ v₂.val := by
          have := Finset.mem_compl.mp hv₂
          simp only [A, Finset.mem_filter, Finset.mem_univ, true_and, not_lt] at this
          exact this
        exact Fin.ext (by omega)
      have hgeom : ∑ v ∈ Aᶜ, (ρ ^ 2) ^ (v.val - L) ≤ 1 / (1 - ρ ^ 2) := by
        rw [← Finset.sum_image (f := fun k : ℕ => (ρ ^ 2) ^ k) (fun x hx y hy h => hinj hx hy h)]
        have hs := (summable_geometric_of_lt_one hρ2_nonneg hρ2_lt).sum_le_tsum
          (Aᶜ.image (fun v : Fin N => v.val - L)) (fun _ _ => pow_nonneg hρ2_nonneg _)
        rwa [tsum_geometric_of_lt_one hρ2_nonneg hρ2_lt, ← one_div] at hs
      calc ∑ v ∈ Aᶜ, ρ ^ (2 * (pathGraph N).dist u v)
          ≤ ∑ v ∈ Aᶜ, ρ ^ (2 * (L - 1 - u.val) + 2) * (ρ ^ 2) ^ (v.val - L) :=
            Finset.sum_le_sum hterm
        _ = ρ ^ (2 * (L - 1 - u.val) + 2) * ∑ v ∈ Aᶜ, (ρ ^ 2) ^ (v.val - L) := by
            rw [← Finset.mul_sum]
        _ ≤ ρ ^ (2 * (L - 1 - u.val) + 2) * (1 / (1 - ρ ^ 2)) :=
            mul_le_mul_of_nonneg_left hgeom (pow_nonneg hρ_nonneg _)
        _ = (1 / (1 - ρ ^ 2)) * ρ ^ (2 * (L - 1 - u.val) + 2) := by ring
    have hsqrt_bound : ∀ u ∈ A,
        Real.sqrt (∑ v ∈ Aᶜ, ρ ^ (2 * (pathGraph N).dist u v)) ≤
          Real.sqrt (1 / (1 - ρ ^ 2)) * (ρ * ρ ^ (L - 1 - u.val)) := by
      intro u hu
      have h1 := Real.sqrt_le_sqrt (hcompl_bound u hu)
      have hsq : ρ ^ (2 * (L - 1 - u.val) + 2) = (ρ * ρ ^ (L - 1 - u.val)) ^ 2 := by
        rw [mul_pow, ← pow_mul, ← pow_add, mul_comm (L - 1 - u.val) 2, add_comm 2]
      rw [hsq, Real.sqrt_mul (by positivity),
        Real.sqrt_sq (mul_nonneg hρ_nonneg (pow_nonneg hρ_nonneg _))] at h1
      exact h1
    have hA_inj : Set.InjOn (fun u : Fin N => L - 1 - u.val) (A : Finset (Fin N)) := by
      intro u₁ hu₁ u₂ hu₂ heq
      dsimp only at heq
      have h1 : u₁.val < L := (Finset.mem_filter.mp hu₁).2
      have h2 : u₂.val < L := (Finset.mem_filter.mp hu₂).2
      exact Fin.ext (by omega)
    have hA_geom : ∑ u ∈ A, ρ ^ (L - 1 - u.val) ≤ 1 / (1 - ρ) := by
      rw [← Finset.sum_image (f := fun k : ℕ => ρ ^ k) (fun x hx y hy h => hA_inj hx hy h)]
      have hs := (summable_geometric_of_lt_one hρ_nonneg hρ_lt).sum_le_tsum
        (A.image (fun u : Fin N => L - 1 - u.val)) (fun _ _ => pow_nonneg hρ_nonneg _)
      rwa [tsum_geometric_of_lt_one hρ_nonneg hρ_lt, ← one_div] at hs
    have hsum_A : ∑ u ∈ A, Real.sqrt (∑ v ∈ Aᶜ, ρ ^ (2 * (pathGraph N).dist u v)) ≤
        Real.sqrt (1 / (1 - ρ ^ 2)) * (ρ / (1 - ρ)) := by
      calc ∑ u ∈ A, Real.sqrt (∑ v ∈ Aᶜ, ρ ^ (2 * (pathGraph N).dist u v))
          ≤ ∑ u ∈ A, Real.sqrt (1 / (1 - ρ ^ 2)) * (ρ * ρ ^ (L - 1 - u.val)) :=
            Finset.sum_le_sum hsqrt_bound
        _ = Real.sqrt (1 / (1 - ρ ^ 2)) * ρ * ∑ u ∈ A, ρ ^ (L - 1 - u.val) := by
            simp_rw [← mul_assoc, ← Finset.mul_sum]
        _ ≤ Real.sqrt (1 / (1 - ρ ^ 2)) * ρ * (1 / (1 - ρ)) :=
            mul_le_mul_of_nonneg_left hA_geom (by positivity)
        _ = Real.sqrt (1 / (1 - ρ ^ 2)) * (ρ / (1 - ρ)) := by ring
    calc ((4 / m) * Real.sqrt ((1 / (2 * m)) ^ 2 + (m ^ 2 + 2))) *
          ∑ u ∈ A, Real.sqrt (∑ v ∈ Aᶜ, ρ ^ (2 * (pathGraph N).dist u v))
        ≤ ((4 / m) * Real.sqrt ((1 / (2 * m)) ^ 2 + (m ^ 2 + 2))) *
            (Real.sqrt (1 / (1 - ρ ^ 2)) * (ρ / (1 - ρ))) :=
          mul_le_mul_of_nonneg_left hsum_A (by positivity)
      _ = chainAreaBound m := by
          dsimp only [chainAreaBound, ρ]
          ring

end ChainAreaLaw

end DotProduct.QuantumInfo
