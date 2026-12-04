import A_Dot_Product_Is_All_You_Need_Final
import QuantumInfo.Basic
import QuantumInfo.BosonicEntropy
import QuantumInfo.NoCloning
import QuantumInfo.PartialTrace
import QuantumInfo.Channels
import QuantumInfo.CHSH
import QuantumInfo.RelativeEntropy
import QuantumInfo.GaussianCV
import QuantumInfo.GaussianMaxEnt
import QuantumInfo.LatticeAreaLaw
import QuantumInfo.UnruhKMS
import QuantumInfo.ReehSchliederHarvesting

/-!
# Quantum Information Bridge to `DotProduct`

Connects all three Quantum Information Theory tracks directly to Paper 1's concrete Fock
space `H := DotProduct.momentumFock (volume : Measure (EuclideanSpace ℝ (Fin (n + 1))))`
and `DotProduct.NormalMixture`:

* **Track 1 (Open Systems & QIT Core):** `NoCloning`, `PartialTrace`, `Channels`, `CHSH`,
  `RelativeEntropy` — culminating in `theorem1_quantum_info_axioms` and
  `theorem1_extended_table1`.
* **Track 2 (CV Gaussian QIT & Area Law):** `GaussianCV`, `GaussianMaxEnt`,
  `LatticeAreaLaw` — culminating in `theorem1_track2_gaussian_qit`.
* **Track 3 (Relativistic QIT):** `UnruhKMS`, `ReehSchliederHarvesting` — culminating in
  `theorem1_track3_relativistic_qit`.

All eleven QIT predicates and Paper 1's Table 1 axioms are unified in the capstone
`DotProduct.QuantumInfo.theorem1_full_qit_extension`.
-/

namespace DotProduct.QuantumInfo

open MeasureTheory UniformSpace Submodule
open scoped InnerProductSpace TensorProduct ComplexOrder Kronecker SchwartzMap

section BridgeMixtures

variable {H : Type*} [NormedAddCommGroup H] [InnerProductSpace ℂ H] [CompleteSpace H]

/-- Embed a `DotProduct.NormalMixture H` into `StateMixture H`. -/
def toStateMixture (ρ : DotProduct.NormalMixture H) : StateMixture H where
  w := ρ.w
  ψ := ρ.ψ
  hw := ρ.hw
  hsum := ρ.hsum
  hnorm := ρ.hnorm

theorem stateOp_toStateMixture (ρ : DotProduct.NormalMixture H) :
    stateOp (toStateMixture ρ) = DotProduct.densityOp ρ := by
  ext x
  rfl

theorem stateMixTrace_toStateMixture (ρ : DotProduct.NormalMixture H) (K : ClosedSubmodule ℂ H) :
    stateMixTrace (toStateMixture ρ) K = DotProduct.mixTrace ρ K :=
  rfl

end BridgeMixtures

section FockWitnessHelpers

private abbrev FockH (n : ℕ) : Type :=
  DotProduct.momentumFock (volume : Measure (EuclideanSpace ℝ (Fin (n + 1))))

private lemma fockVacuum_norm (n : ℕ) :
    ‖DotProduct.fockVacuum (volume : Measure (EuclideanSpace ℝ (Fin (n + 1))))‖ = 1 := by
  let μ : Measure (EuclideanSpace ℝ (Fin (n + 1))) := volume
  let Ω := DotProduct.fockVacuum μ
  have h1 : inner ℂ Ω Ω = (1 : ℂ) := by
    dsimp [Ω, DotProduct.fockVacuum]
    rw [DotProduct.coherentVec_gram, inner_zero_left, Complex.exp_zero]
  have hsq : ‖Ω‖ ^ 2 = (1 : ℝ) ^ 2 := by
    have hre := congrArg Complex.re h1
    simp only [inner_self_eq_norm_sq_to_K, RCLike.ofReal_eq_complex_ofReal,
      ← Complex.ofReal_pow, Complex.ofReal_re, Complex.one_re] at hre
    simpa using hre
  exact (sq_eq_sq₀ (norm_nonneg _) zero_le_one).mp hsq

private lemma coherentUnit_ball_exists (n : ℕ) :
    ∃ u₀ : Lp ℂ 2 (volume : Measure (EuclideanSpace ℝ (Fin (n + 1)))), ‖u₀‖ = 1 := by
  let μ : Measure (EuclideanSpace ℝ (Fin (n + 1))) := volume
  let B : Set (EuclideanSpace ℝ (Fin (n + 1))) := Metric.ball 0 1
  have hB_meas : MeasurableSet B := Metric.isOpen_ball.measurableSet
  have hB_lt : μ B < ⊤ := measure_ball_lt_top
  have hB_pos : 0 < μ B := Metric.measure_ball_pos μ 0 zero_lt_one
  let v : Lp ℂ 2 μ := indicatorConstLp (2 : ENNReal) hB_meas hB_lt.ne (1 : ℂ)
  have hv_norm_pos : 0 < ‖v‖ := by
    rw [norm_indicatorConstLp (by norm_num : (2 : ENNReal) ≠ 0) (by norm_num : (2 : ENNReal) ≠ ⊤)]
    have htr : 0 < μ.real B := ENNReal.toReal_pos hB_pos.ne' hB_lt.ne
    simpa [norm_one] using Real.rpow_pos_of_pos htr (1 / (2 : ENNReal).toReal)
  refine ⟨((‖v‖⁻¹ : ℝ) : ℂ) • v, ?_⟩
  rw [norm_smul, Complex.norm_real, Real.norm_of_nonneg (inv_nonneg.mpr hv_norm_pos.le),
    inv_mul_cancel₀ hv_norm_pos.ne']

end FockWitnessHelpers

section AbstractPredicates

private def NoCloningLaws (H : Type) [NormedAddCommGroup H] [InnerProductSpace ℂ H] : Prop :=
  (∀ {ψ φ : H}, ‖ψ‖ = 1 → ‖φ‖ = 1 → inner ℂ ψ φ ≠ 0 → ‖inner ℂ ψ φ‖ < 1 →
    ¬ ∃ (U : Completion (H ⊗[ℂ] H) →ₗᵢ[ℂ] Completion (H ⊗[ℂ] H))
      (χ : H) (c₁ c₂ : ℂ), ‖χ‖ = 1 ∧ ‖c₁‖ = 1 ∧ ‖c₂‖ = 1 ∧
      U (tensorPure ψ χ) = c₁ • tensorPure ψ ψ ∧
      U (tensorPure φ χ) = c₂ • tensorPure φ φ) ∧
  (∀ {A : Type} [NormedAddCommGroup A] [InnerProductSpace ℂ A]
    {ψ φ : H}, ‖ψ‖ = 1 → ‖φ‖ = 1 → inner ℂ ψ φ ≠ 0 → ψ ≠ φ →
    ¬ ∃ (U : Completion (Completion (H ⊗[ℂ] H) ⊗[ℂ] A) →ₗᵢ[ℂ]
        Completion (Completion (H ⊗[ℂ] H) ⊗[ℂ] A))
      (χ : H) (a₀ a : A), ‖χ‖ = 1 ∧ ‖a₀‖ = 1 ∧ ‖a‖ = 1 ∧
      U (tensorPure (tensorPure ψ ψ) a₀) = tensorPure (tensorPure ψ χ) a ∧
      U (tensorPure (tensorPure φ φ) a₀) = tensorPure (tensorPure φ χ) a)

private def NoCloningWitness {H : Type} [NormedAddCommGroup H] [InnerProductSpace ℂ H]
    (Ω ψ₀ : H) : Prop :=
  ‖Ω‖ = 1 ∧ ‖ψ₀‖ = 1 ∧
  inner ℂ Ω ψ₀ = (Real.exp (-1 / 2 : ℝ) : ℂ) ∧
  inner ℂ Ω ψ₀ ≠ 0 ∧ ‖inner ℂ Ω ψ₀‖ < 1 ∧
  ¬ ∃ (U : Completion (H ⊗[ℂ] H) →ₗᵢ[ℂ] Completion (H ⊗[ℂ] H))
    (χ : H) (c₁ c₂ : ℂ), ‖χ‖ = 1 ∧ ‖c₁‖ = 1 ∧ ‖c₂‖ = 1 ∧
    U (tensorPure Ω χ) = c₁ • tensorPure Ω Ω ∧
    U (tensorPure ψ₀ χ) = c₂ • tensorPure ψ₀ ψ₀

private def PartialTraceAndPurificationLaws (H : Type)
    [NormedAddCommGroup H] [InnerProductSpace ℂ H] [CompleteSpace H] : Prop :=
  ∃ b : HilbertBasis ℕ ℂ H,
    (∀ ρ : DotProduct.NormalMixture (Completion (H ⊗[ℂ] H)),
      let σ := partialTraceB b (toStateMixture ρ)
      IsSelfAdjoint σ ∧ σ.IsPositive ∧
      (∑' i : ℕ, inner ℂ (b i) (σ (b i))) = 1 ∧
      (∀ {κ : Type} (b' : HilbertBasis κ ℂ H), partialTraceB b' (toStateMixture ρ) = σ) ∧
      (∀ A : H →L[ℂ] H,
        ∑' i : ℕ, inner ℂ (b i) (σ (A (b i))) =
          ∑' m : ℕ, (ρ.w m : ℂ) *
            inner ℂ (ρ.ψ m) (tensorCLM A (ContinuousLinearMap.id ℂ H) (ρ.ψ m))) ∧
      (∀ σ' : H →L[ℂ] H,
        (∀ x : H, inner ℂ x (σ' x) =
          ∑' m : ℕ, (ρ.w m : ℂ) *
            inner ℂ (ρ.ψ m) (tensorCLM (ray x).toSubmodule.starProjection
              (ContinuousLinearMap.id ℂ H) (ρ.ψ m)) * (‖x‖ ^ 2 : ℂ)) →
        σ' = σ) ∧
      (∀ σ' : H →L[ℂ] H,
        (∀ K : ClosedSubmodule ℂ H,
          ∑' i : ℕ, inner ℂ (b i) (σ' (K.toSubmodule.starProjection (b i))) =
            ∑' m : ℕ, (ρ.w m : ℂ) *
              inner ℂ (ρ.ψ m) (tensorCLM K.toSubmodule.starProjection
                (ContinuousLinearMap.id ℂ H) (ρ.ψ m))) →
        σ' = σ)) ∧
    (∀ ρ : DotProduct.NormalMixture H,
      ∃ (Ψ : Completion (H ⊗[ℂ] H)) (hΨ : ‖Ψ‖ = 1),
        (∀ {κ : Type} (b' : HilbertBasis κ ℂ H),
          partialTraceB b' (StateMixture.pure Ψ hΨ) = DotProduct.densityOp ρ) ∧
        (∀ (U_B : H ≃ₗᵢ[ℂ] H) {κ : Type} (b' : HilbertBasis κ ℂ H),
          partialTraceB b'
            (StateMixture.pure (tensorCLM_unitary (LinearIsometryEquiv.refl ℂ H) U_B Ψ)
              (by rw [(tensorCLM_unitary _ _).norm_map, hΨ])) =
            DotProduct.densityOp ρ))

private def ChannelsAndPOVMsLaws (H : Type)
    [NormedAddCommGroup H] [InnerProductSpace ℂ H] [CompleteSpace H] : Prop :=
  (∀ {k : ℕ} (M : POVM (Fin k) H),
    ∃ (V : H →ₗᵢ[ℂ] PiLp 2 (fun _ : Fin k => H))
      (K : Fin k → ClosedSubmodule ℂ (PiLp 2 (fun _ : Fin k => H))),
      (Pairwise fun i j => (K i).toSubmodule ⟂ (K j).toSubmodule) ∧
      (⨆ i, K i = ⊤) ∧
      ∀ i, V.toContinuousLinearMap.adjoint.comp
        ((K i).toSubmodule.starProjection.comp V.toContinuousLinearMap) = M.E i) ∧
  (∀ (Φ : KrausChannel ℕ H H) (ρ : DotProduct.NormalMixture H),
    (krausApply Φ (toStateMixture ρ)).IsPositive ∧
    IsSelfAdjoint (krausApply Φ (toStateMixture ρ)) ∧
    (∀ {κ : Type} (b : HilbertBasis κ ℂ H),
      ∑' j : κ, inner ℂ (b j) (krausApply Φ (toStateMixture ρ) (b j)) = 1) ∧
    (∀ (H_E : Type) [NormedAddCommGroup H_E] [InnerProductSpace ℂ H_E] [CompleteSpace H_E]
      (σ : DotProduct.NormalMixture (Completion (H ⊗[ℂ] H_E))),
      (krausApply (Φ.tensorId H_E) (toStateMixture σ)).IsPositive)) ∧
  (∀ (U : H ≃ₗᵢ[ℂ] H) (ρ : DotProduct.NormalMixture H),
    krausApply (KrausChannel.ofUnitary U) (toStateMixture ρ) =
      (U : H →L[ℂ] H).comp ((DotProduct.densityOp ρ).comp (U.symm : H →L[ℂ] H))) ∧
  (∀ (K : ClosedSubmodule ℂ H) (ρ : DotProduct.NormalMixture H),
    krausApply (KrausChannel.ofLuders K) (toStateMixture ρ) =
      K.toSubmodule.starProjection.comp
        ((DotProduct.densityOp ρ).comp K.toSubmodule.starProjection) +
      K.toSubmoduleᗮ.starProjection.comp
        ((DotProduct.densityOp ρ).comp K.toSubmoduleᗮ.starProjection)) ∧
  (∀ {H_E : Type} [NormedAddCommGroup H_E] [InnerProductSpace ℂ H_E] [CompleteSpace H_E]
    (V : H →ₗᵢ[ℂ] Completion (H ⊗[ℂ] H_E)) (e : HilbertBasis ℕ ℂ H_E)
    (B : H →L[ℂ] H) (x : H),
    ∑' j, inner ℂ ((stinespringToKraus V e).K j x) (B ((stinespringToKraus V e).K j x)) =
      inner ℂ (V x) (tensorLeftOp B H_E (V x)))

private def LocalNoSignalingLaws (H : Type)
    [NormedAddCommGroup H] [InnerProductSpace ℂ H] [CompleteSpace H] : Prop :=
  (∀ {κ : Type} (b_B : HilbertBasis κ ℂ H) (U_B : H ≃ₗᵢ[ℂ] H)
    (ρ : DotProduct.NormalMixture (Completion (H ⊗[ℂ] H))),
    let U := tensorCLM_unitary (LinearIsometryEquiv.refl ℂ H) U_B
    let ρ' := StateMixture.map U.toLinearIsometry (toStateMixture ρ)
    partialTraceB b_B ρ' = partialTraceB b_B (toStateMixture ρ) ∧
    ∀ A : H →L[ℂ] H,
      ∑' k : ℕ, (ρ'.w k : ℂ) *
          inner ℂ (ρ'.ψ k) (tensorCLM A (ContinuousLinearMap.id ℂ H) (ρ'.ψ k)) =
        ∑' k : ℕ, (ρ.w k : ℂ) *
          inner ℂ (ρ.ψ k) (tensorCLM A (ContinuousLinearMap.id ℂ H) (ρ.ψ k))) ∧
  (∀ (K : ClosedSubmodule ℂ H) (ρ : DotProduct.NormalMixture (Completion (H ⊗[ℂ] H)))
    (A : H →L[ℂ] H),
    let P₁ := tensorCLM (ContinuousLinearMap.id ℂ H) K.toSubmodule.starProjection
    let P₂ := tensorCLM (ContinuousLinearMap.id ℂ H) Kᗮ.toSubmodule.starProjection
    ∑' k : ℕ, (ρ.w k : ℂ) *
        (inner ℂ (P₁ (ρ.ψ k)) (tensorCLM A (ContinuousLinearMap.id ℂ H) (P₁ (ρ.ψ k))) +
         inner ℂ (P₂ (ρ.ψ k)) (tensorCLM A (ContinuousLinearMap.id ℂ H) (P₂ (ρ.ψ k)))) =
      ∑' k : ℕ, (ρ.w k : ℂ) *
        inner ℂ (ρ.ψ k) (tensorCLM A (ContinuousLinearMap.id ℂ H) (ρ.ψ k)))

private def BellTsirelsonBoundsLaws (H : Type)
    [NormedAddCommGroup H] [InnerProductSpace ℂ H] [CompleteSpace H] : Prop :=
  (∀ {Ω : Type} [MeasurableSpace Ω] (ν : Measure Ω) [IsProbabilityMeasure ν]
    {a₀ a₁ b₀ b₁ : Ω → ℝ},
    Measurable a₀ → Measurable a₁ → Measurable b₀ → Measurable b₁ →
    (∀ ω, a₀ ω ∈ Set.Icc (-1 : ℝ) 1) → (∀ ω, a₁ ω ∈ Set.Icc (-1 : ℝ) 1) →
    (∀ ω, b₀ ω ∈ Set.Icc (-1 : ℝ) 1) → (∀ ω, b₁ ω ∈ Set.Icc (-1 : ℝ) 1) →
    |∫ ω, (a₀ ω * b₀ ω + a₀ ω * b₁ ω + a₁ ω * b₀ ω - a₁ ω * b₁ ω) ∂ν| ≤ 2) ∧
  (∀ {A₀ A₁ B₀ B₁ : Completion (H ⊗[ℂ] H) →L[ℂ] Completion (H ⊗[ℂ] H)},
    A₀ * A₀ = 1 → A₁ * A₁ = 1 → B₀ * B₀ = 1 → B₁ * B₁ = 1 →
    IsSelfAdjoint A₀ → IsSelfAdjoint A₁ → IsSelfAdjoint B₀ → IsSelfAdjoint B₁ →
    A₀ * B₀ = B₀ * A₀ → A₀ * B₁ = B₁ * A₀ → A₁ * B₀ = B₀ * A₁ → A₁ * B₁ = B₁ * A₁ →
    ‖chshOp A₀ A₁ B₀ B₁‖ ≤ 2 * Real.sqrt 2) ∧
  (∀ {A₀ A₁ B₀ B₁ : Completion (H ⊗[ℂ] H) →L[ℂ] Completion (H ⊗[ℂ] H)},
    A₀ * A₀ = 1 → A₁ * A₁ = 1 → B₀ * B₀ = 1 → B₁ * B₁ = 1 →
    IsSelfAdjoint A₀ → IsSelfAdjoint A₁ → IsSelfAdjoint B₀ → IsSelfAdjoint B₁ →
    A₀ * B₀ = B₀ * A₀ → A₀ * B₁ = B₁ * A₀ → A₁ * B₀ = B₀ * A₁ → A₁ * B₁ = B₁ * A₁ →
    ∀ {ψ : Completion (H ⊗[ℂ] H)}, ‖ψ‖ = 1 →
      |(inner ℂ ψ (chshOp A₀ A₁ B₀ B₁ ψ)).re| ≤ 2 * Real.sqrt 2)

private def BellViolationFromVector {H : Type} [NormedAddCommGroup H] [InnerProductSpace ℂ H]
    [CompleteSpace H] (Ω : H) : Prop :=
  ∃ e₁ : H, ‖e₁‖ = 1 ∧ inner ℂ Ω e₁ = 0 ∧
    ∃ A₀ A₁ B₀ B₁ : Completion (H ⊗[ℂ] H) →L[ℂ] Completion (H ⊗[ℂ] H),
      IsSelfAdjoint A₀ ∧ IsSelfAdjoint A₁ ∧ IsSelfAdjoint B₀ ∧ IsSelfAdjoint B₁ ∧
      A₀ * A₀ = 1 ∧ A₁ * A₁ = 1 ∧ B₀ * B₀ = 1 ∧ B₁ * B₁ = 1 ∧
      A₀ * B₀ = B₀ * A₀ ∧ A₀ * B₁ = B₁ * A₀ ∧ A₁ * B₀ = B₀ * A₁ ∧ A₁ * B₁ = B₁ * A₁ ∧
      let Ψ : Completion (H ⊗[ℂ] H) :=
        ((Real.sqrt 2)⁻¹ : ℂ) • (tensorPure Ω Ω + tensorPure e₁ e₁)
      ‖Ψ‖ = 1 ∧
      (inner ℂ Ψ (chshOp A₀ A₁ B₀ B₁ Ψ)).re = 2 * Real.sqrt 2 ∧
      2 < (inner ℂ Ψ (chshOp A₀ A₁ B₀ B₁ Ψ)).re

end AbstractPredicates

section QuantumInfoPredicates

/-- 1. Universal no-cloning on rays, no-deleting, and an explicit coherent-state non-cloning
witness on `momentumFock volume`. -/
def QITNoCloning (n : ℕ) : Prop :=
  let μ : Measure (EuclideanSpace ℝ (Fin (n + 1))) := volume
  NoCloningLaws (FockH n) ∧
  (∃ u₀ : Lp ℂ 2 μ, ‖u₀‖ = 1 ∧
    let Ω : FockH n := DotProduct.fockVacuum μ
    let c₀ : FockH n := DotProduct.coherentVec μ u₀
    let ψ₀ : FockH n := (‖c₀‖⁻¹ : ℂ) • c₀
    NoCloningWitness Ω ψ₀)

/-- 2. Partial trace existence, basis independence, unit trace, marginal uniqueness (via both ray
polarization and basis-trace Sum Rule), and purification with unitary freedom on `H ⊗̂ H`. -/
def QITPartialTraceAndPurification (n : ℕ) : Prop :=
  PartialTraceAndPurificationLaws (FockH n)

/-- 3. Finite Naimark dilation, Kraus CPTP trace preservation & complete positivity, unitary
and non-selective Lüders channels, and Stinespring-to-Kraus dilation on `momentumFock volume`. -/
def QITChannelsAndPOVMs (n : ℕ) : Prop :=
  ChannelsAndPOVMsLaws (FockH n)

/-- 4. Local unitary and non-selective Lüders no-signaling paired with relativistic spacelike
field commutativity (`Table1SpacelikeCommutativity`). -/
def QITNoSignaling (n : ℕ) (ħ m : ℝ) (hħ : 0 < ħ) (hm : 0 < m) : Prop :=
  LocalNoSignalingLaws (FockH n) ∧ DotProduct.Table1SpacelikeCommutativity n hħ.le hm

/-- 5. Classical CHSH bound, Tsirelson norm & expectation bounds, and an explicit `2 * √2` Bell
violation on `Completion (H ⊗[ℂ] H)` seeded from `fockVacuum volume`. -/
def QITBellTsirelson (n : ℕ) : Prop :=
  BellTsirelsonBoundsLaws (FockH n) ∧
  BellViolationFromVector (DotProduct.fockVacuum (volume : Measure (EuclideanSpace ℝ (Fin (n + 1)))))

/-- 6. Finite-dimensional quantum relative entropy, Klein's inequality, von Neumann entropy bounds
and unitary invariance, quantum mutual information, and subadditivity. -/
def QITRelativeEntropy.{u} : Prop :=
  (∀ {ι : Type u} [Fintype ι] [DecidableEq ι] (ρ σ : PosDefDensity ι),
    0 ≤ relEntropy ρ σ) ∧
  (∀ {ι : Type u} [Fintype ι] [DecidableEq ι] (ρ σ : PosDefDensity ι),
    relEntropy ρ σ = 0 ↔ ρ.M = σ.M) ∧
  (∀ {ι : Type u} [Fintype ι] [DecidableEq ι] (ρ : PosDefDensity ι),
    0 ≤ vnEntropy ρ) ∧
  (∀ {ι : Type u} [Fintype ι] [DecidableEq ι] [Nonempty ι] (ρ : PosDefDensity ι),
    vnEntropy ρ ≤ Real.log (Fintype.card ι)) ∧
  (∀ {ι : Type u} [Fintype ι] [DecidableEq ι] (U : Matrix.unitaryGroup ι ℂ) (ρ : PosDefDensity ι),
    vnEntropy (conjUnitary U ρ) = vnEntropy ρ) ∧
  (∀ {α β : Type u} [Fintype α] [Fintype β] [DecidableEq α] [DecidableEq β]
    (ρ_AB : PosDefDensity (α × β)),
    mutualInfo ρ_AB =
      relEntropy ρ_AB (kroneckerDensity (matPartialTraceR ρ_AB) (matPartialTraceL ρ_AB)) ∧
    0 ≤ mutualInfo ρ_AB ∧
    vnEntropy ρ_AB ≤ vnEntropy (matPartialTraceR ρ_AB) + vnEntropy (matPartialTraceL ρ_AB) ∧
    (mutualInfo ρ_AB = 0 ↔
      ρ_AB.M = (kroneckerDensity (matPartialTraceR ρ_AB) (matPartialTraceL ρ_AB)).M))

end QuantumInfoPredicates

section Proofs

private lemma noCloningLaws_holds (H : Type) [NormedAddCommGroup H] [InnerProductSpace ℂ H] :
    NoCloningLaws H :=
  ⟨fun hψ hφ hinner hlt => no_cloning_ray hψ hφ hinner hlt,
   fun {_A} _ _ _ _ hψ hφ hinner hne => no_deleting_isometry hψ hφ hinner hne⟩

private lemma noCloningWitness_holds {H : Type} [NormedAddCommGroup H] [InnerProductSpace ℂ H]
    {Ω ψ₀ : H} (hΩ : ‖Ω‖ = 1) (hψ₀ : ‖ψ₀‖ = 1)
    (hinner_eq : inner ℂ Ω ψ₀ = (Real.exp (-1 / 2 : ℝ) : ℂ)) :
    NoCloningWitness Ω ψ₀ := by
  have hinner_ne : inner ℂ Ω ψ₀ ≠ 0 := by
    rw [hinner_eq]
    exact Complex.ofReal_ne_zero.mpr (Real.exp_ne_zero _)
  have hinner_lt : ‖inner ℂ Ω ψ₀‖ < 1 := by
    rw [hinner_eq, Complex.norm_real, Real.norm_of_nonneg (Real.exp_pos _).le]
    calc Real.exp (-1 / 2 : ℝ) < Real.exp 0 := Real.exp_lt_exp.mpr (by norm_num)
      _ = 1 := Real.exp_zero
  exact ⟨hΩ, hψ₀, hinner_eq, hinner_ne, hinner_lt, no_cloning_ray hΩ hψ₀ hinner_ne hinner_lt⟩

private lemma qitNoCloning_holds (n : ℕ) : QITNoCloning n := by
  refine ⟨noCloningLaws_holds (FockH n), ?_⟩
  let μ : Measure (EuclideanSpace ℝ (Fin (n + 1))) := volume
  obtain ⟨u₀, hu₀⟩ := coherentUnit_ball_exists n
  let Ω : FockH n := DotProduct.fockVacuum μ
  let c₀ : FockH n := DotProduct.coherentVec μ u₀
  let ψ₀ : FockH n := (‖c₀‖⁻¹ : ℂ) • c₀
  have hΩ_norm : ‖Ω‖ = 1 := fockVacuum_norm n
  have hc₀_inner : inner ℂ c₀ c₀ = (Real.exp 1 : ℂ) := by
    dsimp [c₀]
    rw [DotProduct.coherentVec_gram, inner_self_eq_norm_sq_to_K, hu₀]
    simp [Complex.ofReal_exp]
  have hc₀_norm_sq : ‖c₀‖ ^ 2 = Real.exp 1 := by
    have hre := congrArg Complex.re hc₀_inner
    simp only [inner_self_eq_norm_sq_to_K, RCLike.ofReal_eq_complex_ofReal,
      ← Complex.ofReal_pow, Complex.ofReal_re] at hre
    exact hre
  have hc₀_norm : ‖c₀‖ = Real.exp (1 / 2 : ℝ) := by
    have hsq : ‖c₀‖ ^ 2 = (Real.exp (1 / 2 : ℝ)) ^ 2 := by
      rw [hc₀_norm_sq, sq, ← Real.exp_add]
      norm_num
    exact (sq_eq_sq₀ (norm_nonneg _) (Real.exp_pos _).le).mp hsq
  have hc₀_ne : c₀ ≠ 0 := norm_ne_zero_iff.mp (by rw [hc₀_norm]; exact (Real.exp_pos _).ne')
  have hψ₀_norm : ‖ψ₀‖ = 1 := norm_smul_inv_norm hc₀_ne
  have hΩ_c₀ : inner ℂ Ω c₀ = (1 : ℂ) := by
    dsimp [Ω, c₀, DotProduct.fockVacuum]
    rw [DotProduct.coherentVec_gram, inner_zero_left, Complex.exp_zero]
  have hinner_eq : inner ℂ Ω ψ₀ = (Real.exp (-1 / 2 : ℝ) : ℂ) := by
    dsimp [ψ₀]
    rw [inner_smul_right, hΩ_c₀, mul_one, hc₀_norm, ← Complex.ofReal_inv, ← Real.exp_neg]
    norm_num
  exact ⟨u₀, hu₀, noCloningWitness_holds hΩ_norm hψ₀_norm hinner_eq⟩

private lemma partialTraceAndPurificationLaws_holds (H : Type)
    [NormedAddCommGroup H] [InnerProductSpace ℂ H] [CompleteSpace H]
    (hb : Nonempty (HilbertBasis ℕ ℂ H)) :
    PartialTraceAndPurificationLaws H := by
  obtain ⟨b⟩ := hb
  refine ⟨b, fun ρ => ?_, fun ρ => ?_⟩
  · refine ⟨partialTraceB_selfAdjoint b (toStateMixture ρ),
      partialTraceB_isPositive b (toStateMixture ρ),
      partialTraceB_trace_eq_one b b (toStateMixture ρ),
      fun b' => partialTraceB_independent_of_basis b' b (toStateMixture ρ),
      fun A => partialTraceB_expectation b b (toStateMixture ρ) A,
      fun σ' hσ' => partialTraceB_unique_of_ray_marginals b (toStateMixture ρ) σ' hσ',
      fun σ' hσ' => partialTraceB_unique_of_marginals b b (toStateMixture ρ) σ' hσ'⟩
  · let Ψ := purifyVec (toStateMixture ρ) b b.orthonormal
    have hΨ : ‖Ψ‖ = 1 := purifyVec_norm (toStateMixture ρ) b b.orthonormal
    refine ⟨Ψ, hΨ, fun {_κ} b' => ?_, fun U_B {_κ} b' => ?_⟩
    · rw [partialTraceB_purifyVec b' (toStateMixture ρ) b b.orthonormal, stateOp_toStateMixture]
    · rw [purifyVec_unitary_freedom b' (toStateMixture ρ) b b.orthonormal U_B,
        stateOp_toStateMixture]

private lemma qitPartialTraceAndPurification_holds (n : ℕ) :
    QITPartialTraceAndPurification n :=
  partialTraceAndPurificationLaws_holds (FockH n) (DotProduct.momentumFock_nat_hilbertBasis n)

private lemma channelsAndPOVMsLaws_holds (H : Type)
    [NormedAddCommGroup H] [InnerProductSpace ℂ H] [CompleteSpace H] :
    ChannelsAndPOVMsLaws H := by
  refine ⟨fun M => naimark_dilation_fin M, fun Φ ρ => ?_, fun U ρ => ?_, fun K ρ => ?_,
    fun V e B x => stinespringToKraus_expectation V e B x⟩
  · exact ⟨krausApply_isPositive Φ (toStateMixture ρ),
      krausApply_selfAdjoint Φ (toStateMixture ρ),
      fun b => krausApply_trace_eq_one b Φ (toStateMixture ρ),
      fun H_E _ _ _ σ => krausApply_completely_positive Φ H_E (toStateMixture σ)⟩
  · rw [krausApply_ofUnitary, stateOp_toStateMixture]
  · rw [krausApply_ofLuders, stateOp_toStateMixture]

private lemma qitChannelsAndPOVMs_holds (n : ℕ) : QITChannelsAndPOVMs n :=
  channelsAndPOVMsLaws_holds (FockH n)

private lemma localNoSignalingLaws_holds (H : Type)
    [NormedAddCommGroup H] [InnerProductSpace ℂ H] [CompleteSpace H] :
    LocalNoSignalingLaws H :=
  ⟨fun b_B U_B ρ => no_signaling_local_unitary b_B U_B (toStateMixture ρ),
   fun K ρ A => no_signaling_local_luders K (toStateMixture ρ) A⟩

private lemma qitNoSignaling_holds (n : ℕ) {ħ m : ℝ} (hħ : 0 < ħ) (hm : 0 < m) :
    QITNoSignaling n ħ m hħ hm :=
  ⟨localNoSignalingLaws_holds (FockH n),
   (DotProduct.theorem1_table1_axioms.{0} n hħ hm).2.2.2.2.2.2.2.2.2.2.1⟩

private lemma bellTsirelsonBoundsLaws_holds (H : Type)
    [NormedAddCommGroup H] [InnerProductSpace ℂ H] [CompleteSpace H] :
    BellTsirelsonBoundsLaws H :=
  ⟨by
      intro Ω _ ν _ a₀ a₁ b₀ b₁ ha₀m ha₁m hb₀m hb₁m ha₀ ha₁ hb₀ hb₁
      exact classical_chsh_bound ν ha₀m ha₁m hb₀m hb₁m ha₀ ha₁ hb₀ hb₁,
   fun hA₀ hA₁ hB₀ hB₁ hsA₀ hsA₁ hsB₀ hsB₁ hAB₀₀ hAB₀₁ hAB₁₀ hAB₁₁ =>
      tsirelson_norm_bound hA₀ hA₁ hB₀ hB₁ hsA₀ hsA₁ hsB₀ hsB₁ hAB₀₀ hAB₀₁ hAB₁₀ hAB₁₁,
   fun hA₀ hA₁ hB₀ hB₁ hsA₀ hsA₁ hsB₀ hsB₁ hAB₀₀ hAB₀₁ hAB₁₀ hAB₁₁ _ hψ =>
      tsirelson_expectation_bound hA₀ hA₁ hB₀ hB₁ hsA₀ hsA₁ hsB₀ hsB₁ hAB₀₀ hAB₀₁ hAB₁₀ hAB₁₁ hψ⟩

private lemma bellViolationFromVector_holds {H : Type}
    [NormedAddCommGroup H] [InnerProductSpace ℂ H] [CompleteSpace H]
    (hinf : ¬ Module.Finite ℂ H) {Ω : H} (hΩ : ‖Ω‖ = 1) :
    BellViolationFromVector Ω := by
  obtain ⟨e₁, he₁_orth, he₁_norm⟩ := DotProduct.unit_perpendicular_to_finite hinf (ℂ ∙ Ω)
  have h01 : inner ℂ Ω e₁ = 0 :=
    Submodule.mem_orthogonal_singleton_iff_inner_right.mp he₁_orth
  exact ⟨e₁, he₁_norm, h01, chsh_violation_of_two_orthonormal hΩ he₁_norm h01⟩

private lemma qitBellTsirelson_holds (n : ℕ) : QITBellTsirelson n :=
  ⟨bellTsirelsonBoundsLaws_holds (FockH n),
   bellViolationFromVector_holds (DotProduct.momentumFock_infinite_dim n) (fockVacuum_norm n)⟩

private lemma qitRelativeEntropy_holds : QITRelativeEntropy.{u} :=
  ⟨fun ρ σ => klein_inequality ρ σ,
   fun ρ σ => relEntropy_eq_zero_iff ρ σ,
   fun ρ => vnEntropy_nonneg ρ,
   fun ρ => vnEntropy_le_log_card ρ,
   fun U ρ => vnEntropy_unitary_invariant U ρ,
   fun ρ_AB => ⟨mutualInfo_eq_relEntropy ρ_AB, mutualInfo_nonneg ρ_AB,
     vnEntropy_subadditivity ρ_AB, mutualInfo_eq_zero_iff ρ_AB⟩⟩

/-- **Quantum Information Capstone Theorem on `momentumFock volume`**:
proves all six Quantum Information predicates (no-cloning & no-deleting with coherent-state witness,
partial trace & purification, Naimark/Kraus/Stinespring channels, local no-signaling paired with
spacelike commutativity, CHSH/Tsirelson & `2 * √2` Bell violation, and relative entropy /
Klein's inequality / subadditivity) on the common Fock space. -/
theorem theorem1_quantum_info_axioms.{u} (n : ℕ) {ħ m : ℝ} (hħ : 0 < ħ) (hm : 0 < m) :
    QITNoCloning n ∧
    QITPartialTraceAndPurification n ∧
    QITChannelsAndPOVMs n ∧
    QITNoSignaling n ħ m hħ hm ∧
    QITBellTsirelson n ∧
    QITRelativeEntropy.{u} :=
  ⟨qitNoCloning_holds n,
   qitPartialTraceAndPurification_holds n,
   qitChannelsAndPOVMs_holds n,
   qitNoSignaling_holds n hħ hm,
   qitBellTsirelson_holds n,
   qitRelativeEntropy_holds.{u}⟩

/-- **Extended Table 1 Capstone Theorem**:
unifies all 12 Table 1 von Neumann + Wightman axioms (`DotProduct.theorem1_table1_axioms`) with
all 6 Quantum Information axioms (`theorem1_quantum_info_axioms`) on the single concrete Fock
space `DotProduct.momentumFock volume`. -/
theorem theorem1_extended_table1.{u} (n : ℕ) {ħ m : ℝ} (hħ : 0 < ħ) (hm : 0 < m) :
    (let H := DotProduct.momentumFock (volume : Measure (EuclideanSpace ℝ (Fin (n + 1))))
     DotProduct.Table1HilbertSpace n ħ m ∧
     DotProduct.Table1UnitaryEvolution n ħ m ∧
     DotProduct.Table1TensorProduct (volume : Measure (EuclideanSpace ℝ (Fin (n + 1)))) ∧
     DotProduct.Table1BornRule H ∧
     DotProduct.Table1SelfAdjointObservables H ∧
     DotProduct.Table1ProjectionUpdate.{u} H ∧
     DotProduct.Table1PoincareCovariance n hħ.le hm ∧
     DotProduct.Table1ForwardConeSpectrum n ħ m hm ∧
     DotProduct.Table1UniqueVacuum n ħ m hm ∧
     DotProduct.Table1FieldDistributions n hħ.le hm ∧
     DotProduct.Table1SpacelikeCommutativity n hħ.le hm ∧
     DotProduct.Table1CyclicVacuum n ħ m) ∧
    (QITNoCloning n ∧
     QITPartialTraceAndPurification n ∧
     QITChannelsAndPOVMs n ∧
     QITNoSignaling n ħ m hħ hm ∧
     QITBellTsirelson n ∧
     QITRelativeEntropy.{u}) :=
  ⟨DotProduct.theorem1_table1_axioms.{u} n hħ hm,
   theorem1_quantum_info_axioms.{u} n hħ hm⟩

end Proofs

section Track2AndTrack3Predicates

open Matrix

/-- 7. Continuous-variable Gaussian quantum information: `Sp(2n, ℝ)` closure & inverse formula,
multimode CCR Robertson–Schrödinger uncertainty, symplectic covariance & strict positive
definiteness, Williamson normal form & uncertainty iff, Gaussian entropy bounds, and two-mode
squeezed vacuum covariance & entanglement entropy. -/
def QITGaussianCV : Prop :=
  (∀ {n : ℕ},
    IsSymplectic (1 : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ) ∧
    (∀ {S T : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ},
      IsSymplectic S → IsSymplectic T → IsSymplectic (S * T)) ∧
    (∀ {S : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ},
      IsSymplectic S → S⁻¹ = -(symplecticForm n) * Sᵀ * symplecticForm n)) ∧
  (∀ {n : ℕ} {H : Type} [NormedAddCommGroup H] [InnerProductSpace ℂ H]
    {ψ : H}, ‖ψ‖ = 1 → ∀ {ħ : ℝ} (R : Fin n ⊕ Fin n → (H →ₗ[ℂ] H)),
    (∀ j x y, inner ℂ (R j x) y = inner ℂ x (R j y)) →
    (∀ j k, R j (R k ψ) - R k (R j ψ) =
      (Complex.I * (ħ : ℂ) * (symplecticForm n j k : ℂ)) • ψ) →
    IsQuantumCovariance ħ (ccrCovariance ψ R)) ∧
  (∀ {ħ : ℝ} {σ : Matrix (Fin 1 ⊕ Fin 1) (Fin 1 ⊕ Fin 1) ℝ},
    IsQuantumCovariance ħ σ →
    σ (Sum.inl 0) (Sum.inl 0) * σ (Sum.inr 0) (Sum.inr 0) -
      (σ (Sum.inl 0) (Sum.inr 0)) ^ 2 ≥ (ħ / 2) ^ 2) ∧
  (∀ {n : ℕ} {ħ : ℝ} {S σ : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ},
    IsSymplectic S → IsQuantumCovariance ħ σ → IsQuantumCovariance ħ (S * σ * Sᵀ)) ∧
  (∀ {n : ℕ} {ħ : ℝ}, 0 < ħ →
    ∀ {σ : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ},
    IsQuantumCovariance ħ σ → σ.PosDef) ∧
  (∀ {n : ℕ} {σ : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ},
    σ.PosDef →
    ∃ (S : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ) (ν : Fin n → ℝ),
      IsSymplectic S ∧ (∀ k, 0 < ν k) ∧
      Sᵀ * σ * S = Matrix.fromBlocks (Matrix.diagonal ν) 0 0 (Matrix.diagonal ν)) ∧
  (∀ {n : ℕ} {ħ : ℝ}, 0 < ħ →
    ∀ {σ S : Matrix (Fin n ⊕ Fin n) (Fin n ⊕ Fin n) ℝ} {ν : Fin n → ℝ},
    IsSymplectic S →
    Sᵀ * σ * S = Matrix.fromBlocks (Matrix.diagonal ν) 0 0 (Matrix.diagonal ν) →
    (IsQuantumCovariance ħ σ ↔ ∀ k, ħ / 2 ≤ ν k)) ∧
  (∀ {n : ℕ} {ħ : ℝ}, 0 < ħ → ∀ {ν : Fin n → ℝ},
    (∀ k, ħ / 2 ≤ ν k) →
    0 ≤ gaussianEntropy ħ ν ∧ (gaussianEntropy ħ ν = 0 ↔ ∀ k, ν k = ħ / 2)) ∧
  (∀ {ħ : ℝ}, 0 ≤ ħ → ∀ r : ℝ, IsQuantumCovariance ħ (tmsCov ħ r)) ∧
  (∀ ħ r : ℝ,
    tmsReducedCov ħ r = ((ħ / 2) * Real.cosh (2 * r)) • (1 : Matrix (Fin 1 ⊕ Fin 1) (Fin 1 ⊕ Fin 1) ℝ)) ∧
  (∀ r : ℝ,
    bosonicEntropy (Real.cosh (2 * r) / 2) =
      (Real.cosh r) ^ 2 * Real.log ((Real.cosh r) ^ 2) -
        (Real.sinh r) ^ 2 * Real.log ((Real.sinh r) ^ 2)) ∧
  (∀ {r : ℝ}, 0 < r → 0 < bosonicEntropy (Real.cosh (2 * r) / 2))

/-- 8. Quantum Gibbs maximum entropy, diagonal pinching entropy increase, and infinite-dimensional
bosonic thermal oscillator MaxEnt on `ℕ`. -/
def QITGaussianMaxEnt.{u} : Prop :=
  (∀ {ι : Type u} [Fintype ι] [DecidableEq ι] [Nonempty ι]
    {H : Matrix ι ι ℂ} (hH : H.IsHermitian) (β : ℝ) (ρ : PosDefDensity ι),
    β * (ρ.M * H).trace.re - vnEntropy ρ + Real.log (gibbsPartition hH β) =
      relEntropy ρ (gibbsDensity hH β)) ∧
  (∀ {ι : Type u} [Fintype ι] [DecidableEq ι] [Nonempty ι]
    {H : Matrix ι ι ℂ} (hH : H.IsHermitian) (β : ℝ) (ρ : PosDefDensity ι),
    vnEntropy ρ - β * (ρ.M * H).trace.re ≤
      vnEntropy (gibbsDensity hH β) - β * ((gibbsDensity hH β).M * H).trace.re) ∧
  (∀ {ι : Type u} [Fintype ι] [DecidableEq ι] [Nonempty ι]
    {H : Matrix ι ι ℂ} (hH : H.IsHermitian) (β : ℝ) (ρ : PosDefDensity ι),
    (ρ.M * H).trace.re = ((gibbsDensity hH β).M * H).trace.re →
    vnEntropy ρ ≤ vnEntropy (gibbsDensity hH β)) ∧
  (∀ {ι : Type u} [Fintype ι] [DecidableEq ι] (ρ : PosDefDensity ι),
    vnEntropy ρ ≤ vnEntropy (diagDensity ρ) ∧
    (vnEntropy ρ = vnEntropy (diagDensity ρ) ↔ ρ.M = (diagDensity ρ).M)) ∧
  (∀ (nbar : ℝ) (hn : 0 < nbar),
    HasSum (thermalOscillatorDist nbar hn) 1 ∧
    HasSum (fun k : ℕ => (k : ℝ) * thermalOscillatorDist nbar hn k) nbar ∧
    HasSum
      (fun k : ℕ => -(thermalOscillatorDist nbar hn k * Real.log (thermalOscillatorDist nbar hn k)))
      (bosonicEntropy (nbar + 1 / 2))) ∧
  (∀ (nbar : ℝ) (hn : 0 < nbar) (q : ℕ → ℝ),
    (∀ k, 0 ≤ q k) →
    HasSum q 1 →
    HasSum (fun k : ℕ => (k : ℝ) * q k) nbar →
    Summable (fun k => -(q k * Real.log (q k))) →
    shannonEntropyNat q ≤ bosonicEntropy (nbar + 1 / 2) ∧
      (shannonEntropyNat q = bosonicEntropy (nbar + 1 / 2) ↔
        q = thermalOscillatorDist nbar hn))

/-- 9. Massive lattice exponential correlation decay (resolvent, `A^{-1/2}`, `A^{1/2}`),
subregion boundary entropy bounds, and size-independent 1D massive chain entanglement area law. -/
def QITLatticeAreaLaw.{u} : Prop :=
  (∀ {V : Type u} [Fintype V] [DecidableEq V] (G : SimpleGraph V) [DecidableRel G.Adj]
    {Δ m : ℝ}, 0 < Δ → ∀ (hm : 0 < m), (∀ v, (G.degree v : ℝ) ≤ Δ) →
    ∀ {u v : V}, G.Reachable u v →
    |(massivePrecision G m)⁻¹ u v| ≤ (1 / m ^ 2) * (Δ / (m ^ 2 + Δ)) ^ (G.dist u v) ∧
    |(matInvSqrt (massivePrecision_posDef G hm)) u v| ≤
      (1 / m) * (Δ / (m ^ 2 + Δ)) ^ (G.dist u v) ∧
    |(matSqrt (massivePrecision_posDef G hm)) u v| ≤
      (2 * Real.sqrt (m ^ 2 + Δ)) * (Δ / (m ^ 2 + Δ)) ^ (G.dist u v)) ∧
  (∀ {V : Type u} [Fintype V] [DecidableEq V] (G : SimpleGraph V) [DecidableRel G.Adj]
    {m : ℝ} (hm : 0 < m) (A : Finset V),
    subregionEntropy G hm A ≤
      (4 / m) * ∑ u ∈ A, Real.sqrt (∑ v ∈ Aᶜ,
        ((groundStateX G hm u v) ^ 2 + (groundStateP G hm u v) ^ 2))) ∧
  (∀ {V : Type u} [Fintype V] [DecidableEq V] (G : SimpleGraph V) [DecidableRel G.Adj]
    {Δ m : ℝ}, 0 < Δ → ∀ (hm : 0 < m), (∀ v, (G.degree v : ℝ) ≤ Δ) →
    G.Connected → ∀ (A : Finset V),
    subregionEntropy G hm A ≤
      ((4 / m) * Real.sqrt ((1 / (2 * m)) ^ 2 + (m ^ 2 + Δ))) *
        ∑ u ∈ A, Real.sqrt (∑ v ∈ Aᶜ, (Δ / (m ^ 2 + Δ)) ^ (2 * G.dist u v))) ∧
  (∀ (N L : ℕ) {m : ℝ} (hm : 0 < m),
    subregionEntropy (pathGraph N) hm (Finset.univ.filter (fun i : Fin N => i.val < L)) ≤
      chainAreaBound m)

/-- 10. Relativistic Bisognano–Wichmann half-turn, exact `2π`-KMS analyticity (two-point,
Wightman boost boundary, and Weyl algebra), Unruh temperature scaling, and Planck detailed balance /
occupation on `DotProduct.momentumFock volume` at scales `(n, ħ, m)`. -/
def QITUnruhKMS (n : ℕ) (ħ m : ℝ) (hħ : 0 < ħ) (hm : 0 < m) : Prop :=
  (∀ (u : MassShell.Space (n + 1)) (p : Spacetime (n + 1)),
    DotProduct.Extension.complexNormalRotation u Real.pi ((p.1 : ℂ) * Complex.I) p.2 =
      (((wedgeReflection u p).1 : ℂ) * Complex.I,
        fun j => ((wedgeReflection u p).2 j : ℂ))) ∧
  (∀ (u : MassShell.Space (n + 1)) (z : ℂ) (x : MassShell.Space (n + 1)),
    DotProduct.Extension.complexNormalRotation u (2 * Real.pi) z x =
      (z, fun j => (x j : ℂ))) ∧
  (∀ {u : MassShell.Space (n + 1)}, ‖u‖ = 1 → ∀ {a : ℝ}, 0 < a → ∀ τ : ℝ,
    rindlerWorldline u a τ ∈ RightRindlerWedge u) ∧
  (∀ {u : MassShell.Space (n + 1)} (hu : ‖u‖ = 1) (a τ₀ τ : ℝ),
    DotProduct.directionalBoostLorentz u hu (a * τ₀) (rindlerWorldline u a τ) =
      rindlerWorldline u a (τ + τ₀)) ∧
  (∀ (u : MassShell.Space (n + 1)) (f : Spacetime (n + 1) → ℝ) (s : ℝ)
    (kPerp : EuclideanSpace ℝ (Fin n)),
    wedgeWavepacket u m f ((s : ℂ) - Real.pi * Complex.I) kPerp =
      star (wedgeWavepacket u m f (s : ℂ) (-kPerp))) ∧
  (∀ (u : MassShell.Space (n + 1)), ‖u‖ = 1 →
    ∀ {f g : 𝓢(Spacetime (n + 1), ℝ)}, HasCompactSupport f → HasCompactSupport g →
    tsupport (f : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u →
    tsupport (g : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u →
    DifferentiableOn ℂ (unruhTwoPointStrip u ħ m f g)
        {z : ℂ | -2 * Real.pi < z.im ∧ z.im < 0} ∧
      ContinuousOn (unruhTwoPointStrip u ħ m f g)
        {z : ℂ | -2 * Real.pi ≤ z.im ∧ z.im ≤ 0} ∧
      (∀ η : ℝ,
        unruhTwoPointStrip u ħ m f g (η : ℂ) =
          inner ℂ
            (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ.le hm
              (DotProduct.FeatureDensity.ofRealSchwartz f))
            (DotProduct.directionalBoostUnitary n m hm u (-η)
              (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ.le hm
                (DotProduct.FeatureDensity.ofRealSchwartz g)))) ∧
      (∀ η : ℝ,
        unruhTwoPointStrip u ħ m f g ((η : ℂ) - 2 * Real.pi * Complex.I) =
          inner ℂ
            (DotProduct.directionalBoostUnitary n m hm u (-η)
              (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ.le hm
                (DotProduct.FeatureDensity.ofRealSchwartz g)))
            (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ.le hm
              (DotProduct.FeatureDensity.ofRealSchwartz f)) ∧
          unruhTwoPointStrip u ħ m f g ((η : ℂ) - 2 * Real.pi * Complex.I) =
            star (unruhTwoPointStrip u ħ m f g (η : ℂ)))) ∧
  (∀ (u : MassShell.Space (n + 1)) (hu : ‖u‖ = 1) (η : ℝ)
    {f g : 𝓢(Spacetime (n + 1), ℝ)}, HasCompactSupport f → HasCompactSupport g →
    tsupport (f : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u →
    tsupport (g : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u →
    let W := fun h => DotProduct.Extension.unitaryWightmanField (n + 1) ħ m hħ.le hm
      (DotProduct.FeatureDensity.ofRealSchwartz h)
    let g_η := lorentzSchwartzReal (DotProduct.directionalBoostLorentz u hu (-η)) g
    unruhTwoPointStrip u ħ m f g (η : ℂ) =
      inner ℂ (DotProduct.fockVacuum volume) (W f (W g_η (DotProduct.fockVacuumFin volume))).1 ∧
    unruhTwoPointStrip u ħ m f g ((η : ℂ) - 2 * Real.pi * Complex.I) =
      inner ℂ (DotProduct.fockVacuum volume) (W g_η (W f (DotProduct.fockVacuumFin volume))).1) ∧
  (∀ (u : MassShell.Space (n + 1)), ‖u‖ = 1 →
    ∀ {f g : 𝓢(Spacetime (n + 1), ℝ)}, HasCompactSupport f → HasCompactSupport g →
    tsupport (f : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u →
    tsupport (g : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u →
    DifferentiableOn ℂ (unruhWeylStrip u ħ m f g)
        {z : ℂ | -2 * Real.pi < z.im ∧ z.im < 0} ∧
      ContinuousOn (unruhWeylStrip u ħ m f g)
        {z : ℂ | -2 * Real.pi ≤ z.im ∧ z.im ≤ 0} ∧
      (∀ η : ℝ,
        unruhWeylStrip u ħ m f g (η : ℂ) =
          inner ℂ
            (DotProduct.coherentVec volume
              (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ.le hm
                (DotProduct.FeatureDensity.ofRealSchwartz f)))
            (DotProduct.coherentVec volume
              (DotProduct.directionalBoostUnitary n m hm u (-η)
                (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ.le hm
                  (DotProduct.FeatureDensity.ofRealSchwartz g))))) ∧
      (∀ η : ℝ,
        unruhWeylStrip u ħ m f g ((η : ℂ) - 2 * Real.pi * Complex.I) =
          inner ℂ
            (DotProduct.coherentVec volume
              (DotProduct.directionalBoostUnitary n m hm u (-η)
                (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ.le hm
                  (DotProduct.FeatureDensity.ofRealSchwartz g))))
            (DotProduct.coherentVec volume
              (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ.le hm
                (DotProduct.FeatureDensity.ofRealSchwartz f))) ∧
          unruhWeylStrip u ħ m f g ((η : ℂ) - 2 * Real.pi * Complex.I) =
            star (unruhWeylStrip u ħ m f g (η : ℂ)))) ∧
  (∀ (u : MassShell.Space (n + 1)), ‖u‖ = 1 → ∀ {a : ℝ}, 0 < a →
    ∀ {f g : 𝓢(Spacetime (n + 1), ℝ)}, HasCompactSupport f → HasCompactSupport g →
    tsupport (f : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u →
    tsupport (g : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u →
    DifferentiableOn ℂ (rindlerTwoPointStrip u ħ m a f g)
        {w : ℂ | -unruhInverseTemp a < w.im ∧ w.im < 0} ∧
      ContinuousOn (rindlerTwoPointStrip u ħ m a f g)
        {w : ℂ | -unruhInverseTemp a ≤ w.im ∧ w.im ≤ 0} ∧
      (∀ τ : ℝ,
        rindlerTwoPointStrip u ħ m a f g (τ : ℂ) =
          inner ℂ
            (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ.le hm
              (DotProduct.FeatureDensity.ofRealSchwartz f))
            (DotProduct.directionalBoostUnitary n m hm u (-(a * τ))
              (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ.le hm
                (DotProduct.FeatureDensity.ofRealSchwartz g)))) ∧
      (∀ τ : ℝ,
        rindlerTwoPointStrip u ħ m a f g ((τ : ℂ) - (unruhInverseTemp a : ℂ) * Complex.I) =
          inner ℂ
            (DotProduct.directionalBoostUnitary n m hm u (-(a * τ))
              (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ.le hm
                (DotProduct.FeatureDensity.ofRealSchwartz g)))
            (DotProduct.Extension.unitaryShellFeature (n + 1) ħ m hħ.le hm
              (DotProduct.FeatureDensity.ofRealSchwartz f)) ∧
          rindlerTwoPointStrip u ħ m a f g ((τ : ℂ) - (unruhInverseTemp a : ℂ) * Complex.I) =
            star (rindlerTwoPointStrip u ħ m a f g (τ : ℂ)))) ∧
  (∀ (u : MassShell.Space (n + 1)), ‖u‖ = 1 →
    ∀ {f : 𝓢(Spacetime (n + 1), ℝ)}, HasCompactSupport f →
    tsupport (f : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u →
    ∀ (κ : ℝ) (kPerp : EuclideanSpace ℝ (Fin n)),
      ‖rindlerMode u m f (-κ) (-kPerp)‖ ^ 2 =
        Real.exp (2 * Real.pi * κ) * ‖rindlerMode u m f κ kPerp‖ ^ 2) ∧
  (∀ (u : MassShell.Space (n + 1)), ‖u‖ = 1 → ∀ {a : ℝ}, 0 < a →
    ∀ {f : 𝓢(Spacetime (n + 1), ℝ)}, HasCompactSupport f →
    tsupport (f : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u →
    ∀ (ω : ℝ) (kPerp : EuclideanSpace ℝ (Fin n)),
      ‖rindlerFreqMode u m a f (-ω) (-kPerp)‖ ^ 2 =
        Real.exp (unruhInverseTemp a * ω) * ‖rindlerFreqMode u m a f ω kPerp‖ ^ 2) ∧
  (∀ (u : MassShell.Space (n + 1)), ‖u‖ = 1 →
    ∀ {f : 𝓢(Spacetime (n + 1), ℝ)}, HasCompactSupport f →
    tsupport (f : Spacetime (n + 1) → ℝ) ⊆ RightRindlerWedge u →
    ∀ {κ : ℝ}, 0 < κ → ∀ (kPerp : EuclideanSpace ℝ (Fin n)),
      rindlerMode u m f κ kPerp ≠ 0 →
      ‖rindlerMode u m f κ kPerp‖ ^ 2 /
          (‖rindlerMode u m f (-κ) (-kPerp)‖ ^ 2 - ‖rindlerMode u m f κ kPerp‖ ^ 2) =
        (Real.exp (2 * Real.pi * κ) - 1)⁻¹)

/-- 11. Reeh–Schlieder time-interval cyclicity on `DotProduct.momentumFock volume`, separating
vacuum & positive local fluctuations, strictly positive spacelike vacuum correlations, and
Peres–Horodecki PPT + Unruh–DeWitt vacuum entanglement harvesting at scales `(n, ħ, m)`. -/
def QITReehSchliederHarvesting (n : ℕ) (ħ m : ℝ) (hħ : 0 < ħ) (hm : 0 < m) : Prop :=
  (∀ (ν : Measure ℝ) [IsFiniteMeasure ν], ν (Set.Iio 0) = 0 → ∀ {a b : ℝ}, a < b →
    (∀ t ∈ Set.Ioo a b,
      ∫ lam : ℝ, Complex.exp (-Complex.I * (t : ℂ) * (lam : ℂ)) ∂ν = 0) →
    ∀ t : ℝ, ∫ lam : ℝ, Complex.exp (-Complex.I * (t : ℂ) * (lam : ℂ)) ∂ν = 0) ∧
  (∀ {a b : ℝ}, a < b → ∀ (S : Set (FockH n)),
    (Submodule.span ℂ {y | ∃ t ∈ Set.Ioo a b, ∃ v ∈ S,
        y = DotProduct.fockUnitary (volume : Measure (EuclideanSpace ℝ (Fin (n + 1))))
          (DotProduct.modeDispersion m) (DotProduct.modeDispersion_measurable m) t v}).topologicalClosure =
      (Submodule.span ℂ {y | ∃ t : ℝ, ∃ v ∈ S,
        y = DotProduct.fockUnitary (volume : Measure (EuclideanSpace ℝ (Fin (n + 1))))
          (DotProduct.modeDispersion m) (DotProduct.modeDispersion_measurable m) t v}).topologicalClosure) ∧
  (∀ {H : Type} [NormedAddCommGroup H] [InnerProductSpace ℂ H]
    (Ω : H) (A : H →L[ℂ] H) (ℬ : Set (H →L[ℂ] H)),
    Dense (Submodule.span ℂ {B Ω | B ∈ ℬ} : Set H) →
    (∀ B ∈ ℬ, A.comp B = B.comp A) →
    A Ω = 0 → A = 0) ∧
  (∀ {H : Type} [NormedAddCommGroup H] [InnerProductSpace ℂ H] [CompleteSpace H]
    (Ω : H) (ℬ : Set (H →L[ℂ] H)),
    Dense (Submodule.span ℂ {B Ω | B ∈ ℬ} : Set H) →
    ∀ (K : ClosedSubmodule ℂ H), K ≠ ⊥ →
    (∀ B ∈ ℬ, K.toSubmodule.starProjection.comp B = B.comp K.toSubmodule.starProjection) →
    0 < ‖K.toSubmodule.starProjection Ω‖ ^ 2) ∧
  (∀ (D : ℕ) {w : ℝ}, 0 < w →
    0 < (DotProduct.Extension.physicalHeatKernel D ħ m (w : ℂ)).re ∧
      (DotProduct.Extension.physicalHeatKernel D ħ m (w : ℂ)).im = 0) ∧
  (∀ (f g : 𝓢(DotProduct.Spacetime (n + 1), ℝ)),
    f ≠ 0 → g ≠ 0 →
    (∀ p, 0 ≤ f p) → (∀ p, 0 ≤ g p) →
    HasCompactSupport f → HasCompactSupport g →
    (∀ p ∈ tsupport f, ∀ q ∈ tsupport g, |p.1 - q.1| < ‖p.2 - q.2‖) →
    let W := fun h => DotProduct.Extension.unitaryWightmanField (n + 1) ħ m hħ.le hm
      (DotProduct.FeatureDensity.ofRealSchwartz h)
    0 < (inner ℂ (DotProduct.fockVacuum (volume : Measure (EuclideanSpace ℝ (Fin (n + 1)))))
      (W f (W g (DotProduct.fockVacuumFin (volume : Measure (EuclideanSpace ℝ (Fin (n + 1))))))).1).re) ∧
  (∀ {ρ : Matrix (Fin 2 × Fin 2) (Fin 2 × Fin 2) ℂ},
    IsSeparable2Qubit ρ → (partialTransposeB ρ).PosSemidef) ∧
  (∀ {ρ : Matrix (Fin 2 × Fin 2) (Fin 2 × Fin 2) ℂ},
    ¬ (partialTransposeB ρ).PosSemidef → ¬ IsSeparable2Qubit ρ) ∧
  (∀ {L_AA L_BB d : ℝ} {M : ℂ},
    0 ≤ L_AA → 0 ≤ L_BB → L_AA * L_BB < ‖M‖ ^ 2 →
    ¬ (partialTransposeB (udwDensityMat L_AA L_BB d M)).PosSemidef) ∧
  (∀ {L_AA L_BB d : ℝ} {M : ℂ},
    0 ≤ L_AA → 0 ≤ L_BB → L_AA * L_BB < ‖M‖ ^ 2 →
    ¬ IsSeparable2Qubit (udwDensityMat L_AA L_BB d M))

end Track2AndTrack3Predicates

section Track2AndTrack3Proofs

private lemma qitGaussianCV_holds : QITGaussianCV :=
  ⟨fun {_n} => ⟨isSymplectic_one, fun hS hT => isSymplectic_mul hS hT,
      fun hS => isSymplectic_transpose_inv hS⟩,
   fun {_n _H} _ _ {_ψ} hψ {_ħ} R hR_symm hccr =>
      robertson_schrodinger_of_ccr hψ R hR_symm hccr,
   fun {_ħ _σ} hσ => robertson_schrodinger_one_mode hσ,
   fun {_n _ħ _S _σ} hS hσ => symplectic_preserves_quantumCov hS hσ,
   fun {_n _ħ} hħ {_σ} hσ => quantumCov_posDef hħ hσ,
   fun {_n _σ} hσ => williamson_exists hσ,
   fun {_n _ħ} hħ {_σ _S _ν} hS hdiag => williamson_uncertainty_iff hħ hS hdiag,
   fun {_n _ħ} hħ {_ν} hν => ⟨gaussianEntropy_nonneg hħ hν, gaussianEntropy_eq_zero_iff hħ hν⟩,
   fun {_ħ} hħ r => tmsCov_isQuantumCovariance hħ r,
   fun ħ r => tmsReducedCov_eq ħ r,
   fun r => tms_entanglement_entropy_eq r,
   fun {_r} hr => tms_entanglement_entropy_pos hr⟩

private lemma qitGaussianMaxEnt_holds : QITGaussianMaxEnt.{u} :=
  ⟨fun hH β ρ => free_energy_eq_relEntropy hH β ρ,
   fun hH β ρ => quantum_gibbs_maxent hH β ρ,
   fun hH β ρ hE => quantum_maxent_fixed_energy hH β ρ hE,
   fun ρ => ⟨vnEntropy_le_diag_entropy ρ, vnEntropy_eq_diag_entropy_iff ρ⟩,
   fun nbar hn => ⟨thermalOscillatorDist_hasSum_one nbar hn,
     thermalOscillatorDist_mean nbar hn,
     thermalOscillatorDist_entropy nbar hn⟩,
   fun nbar hn q hq_nn hq_sum hq_mean hq_ent =>
     bosonic_gaussian_maxent nbar hn q hq_nn hq_sum hq_mean hq_ent⟩

private lemma qitLatticeAreaLaw_holds : QITLatticeAreaLaw.{u} :=
  ⟨fun {_V} _ _ G _ {_Δ _m} hΔ hm hdeg {_u _v} hreach =>
     ⟨lattice_resolvent_exp_decay G hΔ hm hdeg hreach,
      lattice_invSqrt_exp_decay G hΔ hm hdeg hreach,
      lattice_sqrt_exp_decay G hΔ hm hdeg hreach⟩,
   fun {_V} _ _ G _ {_m} hm A => subregionEntropy_le_boundary_sum G hm A,
   fun {_V} _ _ G _ {_Δ _m} hΔ hm hdeg hconn A =>
     subregionEntropy_le_exp_boundary_sum G hΔ hm hdeg hconn A,
   fun N L {_m} hm => chain_entanglement_area_law N L hm⟩

private lemma qitUnruhKMS_holds (n : ℕ) {ħ m : ℝ} (hħ : 0 < ħ) (hm : 0 < m) :
    QITUnruhKMS n ħ m hħ hm :=
  ⟨fun u p => complexNormalRotation_pi u p,
   fun u z x => complexNormalRotation_two_pi u z x,
   fun {_u} hu {_a} ha τ => rindlerWorldline_mem_wedge hu ha τ,
   fun {_u} hu a τ₀ τ => rindlerWorldline_boost hu a τ₀ τ,
   fun u f s kPerp => bisognano_wichmann_half_turn u m f s kPerp,
   fun u hu {_f _g} hf_cs hg_cs hf_w hg_w =>
     unruh_kms_two_point u hu hħ.le hm hf_cs hg_cs hf_w hg_w,
   fun u hu η {_f _g} hf_cs hg_cs hf_w hg_w =>
     wightman_boost_kms_boundary u hu hħ.le hm η hf_cs hg_cs hf_w hg_w,
   fun u hu {_f _g} hf_cs hg_cs hf_w hg_w =>
     unruh_kms_weyl u hu hħ.le hm hf_cs hg_cs hf_w hg_w,
   fun u hu {_a} ha {_f _g} hf_cs hg_cs hf_w hg_w =>
     unruh_temperature_scaling u hu hħ.le hm ha hf_cs hg_cs hf_w hg_w,
   fun u hu {_f} hf_cs hf_w κ kPerp =>
     unruh_planck_detailed_balance u hu hm hf_cs hf_w κ kPerp,
   fun u hu {_a} ha {_f} hf_cs hf_w ω kPerp =>
     unruh_planck_detailed_balance_accel u hu hm ha hf_cs hf_w ω kPerp,
   fun u hu {_f} hf_cs hf_w {_κ} hκ kPerp hne =>
     unruh_planck_occupation u hu hm hf_cs hf_w hκ kPerp hne⟩

private lemma qitReehSchliederHarvesting_holds (n : ℕ) {ħ m : ℝ} (hħ : 0 < ħ) (hm : 0 < m) :
    QITReehSchliederHarvesting n ħ m hħ hm :=
  ⟨fun ν _ hsupp {_a _b} hab hzero =>
     reeh_schlieder_spectral_interval ν hsupp hab hzero,
   fun {_a _b} hab S => reeh_schlieder_time_interval_fock m hab S,
   fun {_H} _ _ Ω A ℬ hdense hcomm hAΩ =>
     vacuum_separating_of_cyclic_commuting Ω A ℬ hdense hcomm hAΩ,
   fun {_H} _ _ _ Ω ℬ hdense K hK hcomm =>
     local_proj_vacuum_pos Ω ℬ hdense K hK hcomm,
   fun D {_w} hw => physicalHeatKernel_pos_of_pos D hħ hm hw,
   fun f g hf_ne hg_ne hf_nn hg_nn hf_supp hg_supp hsep =>
     spacelike_vacuum_correlation_pos hħ hm f g hf_ne hg_ne hf_nn hg_nn hf_supp hg_supp hsep,
   fun {_ρ} hρ => ppt_of_separable hρ,
   fun {_ρ} h => entangled_of_not_ppt h,
   fun {_L_AA _L_BB _d _M} hAA hBB hM => udw_harvesting_not_ppt hAA hBB hM,
   fun {_L_AA _L_BB _d _M} hAA hBB hM => udw_harvesting_entangled hAA hBB hM⟩

/-- **Track 2 Gaussian & Lattice QIT Capstone Theorem**:
unifies continuous-variable Gaussian quantum information (`QITGaussianCV`), quantum Gibbs /
diagonal pinching / infinite-dimensional bosonic thermal MaxEnt (`QITGaussianMaxEnt`), and
massive lattice exponential decay & 1D chain entanglement area law (`QITLatticeAreaLaw`). -/
theorem theorem1_track2_gaussian_qit.{u} :
    QITGaussianCV ∧ QITGaussianMaxEnt.{u} ∧ QITLatticeAreaLaw.{u} :=
  ⟨qitGaussianCV_holds, qitGaussianMaxEnt_holds.{u}, qitLatticeAreaLaw_holds.{u}⟩

/-- **Track 3 Relativistic QIT Capstone Theorem on `momentumFock volume`**:
unifies the Bisognano–Wichmann / Unruh `2π`-KMS & Planck theorems (`QITUnruhKMS`) with
Reeh–Schlieder time-interval cyclicity, separating vacuum, spacelike correlation positivity, and
Unruh–DeWitt entanglement harvesting (`QITReehSchliederHarvesting`) at scales `(n, ħ, m)`. -/
theorem theorem1_track3_relativistic_qit (n : ℕ) {ħ m : ℝ} (hħ : 0 < ħ) (hm : 0 < m) :
    QITUnruhKMS n ħ m hħ hm ∧ QITReehSchliederHarvesting n ħ m hħ hm :=
  ⟨qitUnruhKMS_holds n hħ hm, qitReehSchliederHarvesting_holds n hħ hm⟩

/-- **Full QIT Extension Capstone Theorem**:
unifies all 12 Table 1 von Neumann + Wightman axioms (`DotProduct.theorem1_table1_axioms`),
all 6 Track 1 Quantum Information axioms (`theorem1_quantum_info_axioms`), all 3 Track 2
Gaussian & Lattice QIT axioms (`theorem1_track2_gaussian_qit`), and both Track 3 Relativistic
QIT axioms (`theorem1_track3_relativistic_qit`) on the single concrete Fock space
`DotProduct.momentumFock volume`. -/
theorem theorem1_full_qit_extension.{u} (n : ℕ) {ħ m : ℝ} (hħ : 0 < ħ) (hm : 0 < m) :
    (let H := DotProduct.momentumFock (volume : Measure (EuclideanSpace ℝ (Fin (n + 1))))
     DotProduct.Table1HilbertSpace n ħ m ∧
     DotProduct.Table1UnitaryEvolution n ħ m ∧
     DotProduct.Table1TensorProduct (volume : Measure (EuclideanSpace ℝ (Fin (n + 1)))) ∧
     DotProduct.Table1BornRule H ∧
     DotProduct.Table1SelfAdjointObservables H ∧
     DotProduct.Table1ProjectionUpdate.{u} H ∧
     DotProduct.Table1PoincareCovariance n hħ.le hm ∧
     DotProduct.Table1ForwardConeSpectrum n ħ m hm ∧
     DotProduct.Table1UniqueVacuum n ħ m hm ∧
     DotProduct.Table1FieldDistributions n hħ.le hm ∧
     DotProduct.Table1SpacelikeCommutativity n hħ.le hm ∧
     DotProduct.Table1CyclicVacuum n ħ m) ∧
    (QITNoCloning n ∧
     QITPartialTraceAndPurification n ∧
     QITChannelsAndPOVMs n ∧
     QITNoSignaling n ħ m hħ hm ∧
     QITBellTsirelson n ∧
     QITRelativeEntropy.{u}) ∧
    (QITGaussianCV ∧
     QITGaussianMaxEnt.{u} ∧
     QITLatticeAreaLaw.{u}) ∧
    (QITUnruhKMS n ħ m hħ hm ∧
     QITReehSchliederHarvesting n ħ m hħ hm) :=
  ⟨DotProduct.theorem1_table1_axioms.{u} n hħ hm,
   theorem1_quantum_info_axioms.{u} n hħ hm,
   theorem1_track2_gaussian_qit.{u},
   theorem1_track3_relativistic_qit n hħ hm⟩

end Track2AndTrack3Proofs

end DotProduct.QuantumInfo
