# Tracks 1–3: Quantum Information Extensions

[Back to the paper](../README.md) · [Paper 1 proof guide](plane-proof-guide.md)

## Scope and relationship to Paper 1

This extension derives three pillars of **quantum information theory** directly from the Hilbert-space, tensor-product, Born-rule, Lüders-update, Euclidean-lattice, and Lorentz-boost structures proved in Paper 1—introducing **zero additional physical axioms** and **leaving every frozen Paper 1 artifact untouched** ([A_Dot_Product_Is_All_You_Need_Final.lean](../lean/A_Dot_Product_Is_All_You_Need_Final.lean), PDF, TeX, and [release.json](../release.json)).

## Extending Table 1

### Track 1: Open Systems & Quantum Information Core

| von Neumann (Paper 1) | Wightman (Paper 1) | Quantum Information (Track 1) | Lean predicate / file |
|:--|:--|:--|:--|
| Hilbert space (`§3.1`) | Poincaré covariance (`§3.3`) | No-cloning & no-deleting (coherent-state witness) | [`QITNoCloning`](../lean/QuantumInfo/Bridge.lean#L244) · [`NoCloning.lean`](../lean/QuantumInfo/NoCloning.lean) |
| Unitary evolution (`§3.2`) | Forward-cone spectrum (`§3.2`) | Partial trace uniqueness & purification | [`QITPartialTraceAndPurification`](../lean/QuantumInfo/Bridge.lean#L255) · [`PartialTrace.lean`](../lean/QuantumInfo/PartialTrace.lean) |
| Tensor product (`§3.4`) | Unique vacuum (`§3.2`) | POVMs, Naimark, Kraus CPTP & Stinespring | [`QITChannelsAndPOVMs`](../lean/QuantumInfo/Bridge.lean#L260) · [`Channels.lean`](../lean/QuantumInfo/Channels.lean) |
| Born rule (`§3.5`) | Field distributions (`§3.3`) | Local unitary / Lüders & spacelike no-signaling | [`QITNoSignaling`](../lean/QuantumInfo/Bridge.lean#L265) · [`PartialTrace.lean`](../lean/QuantumInfo/PartialTrace.lean) |
| Self-adjoint observables (`§3.5`) | Spacelike commutativity (`§3.3`) | Classical CHSH, Landau, Tsirelson & $2\sqrt{2}$ Bell violation | [`QITBellTsirelson`](../lean/QuantumInfo/Bridge.lean#L270) · [`CHSH.lean`](../lean/QuantumInfo/CHSH.lean) |
| Projection update (`§3.6`) | Cyclic vacuum (`§3.3`) | Klein's inequality, von Neumann entropy & subadditivity | [`QITRelativeEntropy`](../lean/QuantumInfo/Bridge.lean#L276) · [`RelativeEntropy.lean`](../lean/QuantumInfo/RelativeEntropy.lean) |

### Track 2: Continuous-Variable (Gaussian) QIT & Lattice Area Law

| Module | What is proved | Bridge predicate |
|:--|:--|:--|
| [`GaussianCV.lean`](../lean/QuantumInfo/GaussianCV.lean) | Symplectic group $\mathrm{Sp}(2n,\mathbb{R})$, multimode CCR Robertson–Schrödinger uncertainty, strict positivity of physical covariances, Williamson normal form & uncertainty iff, Gaussian entropy, and two-mode squeezed vacuum (EPR) entanglement entropy | [`QITGaussianCV`](../lean/QuantumInfo/Bridge.lean#L490) |
| [`GaussianMaxEnt.lean`](../lean/QuantumInfo/GaussianMaxEnt.lean) | Spectral matrix exponential, finite-dimensional quantum Gibbs MaxEnt (`free_energy_eq_relEntropy`, `quantum_gibbs_maxent`), diagonal pinching entropy increase, and infinite-dimensional bosonic thermal oscillator MaxEnt on $\mathbb{N}$ (`bosonic_gaussian_maxent`) | [`QITGaussianMaxEnt`](../lean/QuantumInfo/Bridge.lean#L536) |
| [`LatticeAreaLaw.lean`](../lean/QuantumInfo/LatticeAreaLaw.lean) | Massive graph Laplacian exponential decay for $(L+m^2)^{-1}$, $(L+m^2)^{-1/2}$, $(L+m^2)^{1/2}$; Schur–Horn / Jensen eigenvalue bound; subregion boundary entropy bound; and size-independent 1D massive chain entanglement area law (`chain_entanglement_area_law`) | [`QITLatticeAreaLaw`](../lean/QuantumInfo/Bridge.lean#L569) |

### Track 3: Relativistic QIT from the Dot Product

| Module | What is proved | Bridge predicate |
|:--|:--|:--|
| [`UnruhKMS.lean`](../lean/QuantumInfo/UnruhKMS.lean) | Rindler wedge reflection as $\theta = \pi$ of `complexNormalRotation` (`§3.3`), $2\pi$-periodicity, accelerated worldlines, Bisognano–Wichmann half-turn, exact $2\pi$-KMS analyticity for two-point, Wightman boost boundary, and Weyl correlations (`unruh_kms_two_point`, `wightman_boost_kms_boundary`, `unruh_kms_weyl`), Unruh temperature scaling (`β_U = 2π/a`), and Planck detailed balance & Bose–Einstein occupation | [`QITUnruhKMS`](../lean/QuantumInfo/Bridge.lean#L596) |
| [`ReehSchliederHarvesting.lean`](../lean/QuantumInfo/ReehSchliederHarvesting.lean) | Positive-energy Schwarz-reflection analyticity and Reeh–Schlieder time-interval cyclicity on `momentumFock volume` (`reeh_schlieder_time_interval_fock`), separating vacuum & strictly positive local vacuum fluctuations, strict positivity of spacelike vacuum correlations from `physicalHeatKernel`, and Peres–Horodecki PPT criterion + Unruh–DeWitt vacuum entanglement harvesting (`udw_harvesting_entangled`) | [`QITReehSchliederHarvesting`](../lean/QuantumInfo/Bridge.lean#L730) |

## Capstones ([`Bridge.lean`](../lean/QuantumInfo/Bridge.lean))

- [`DotProduct.QuantumInfo.theorem1_quantum_info_axioms`](../lean/QuantumInfo/Bridge.lean#L439): Track 1 open-systems QIT on `DotProduct.momentumFock volume`.
- [`DotProduct.QuantumInfo.theorem1_track2_gaussian_qit`](../lean/QuantumInfo/Bridge.lean#L860): Track 2 CV/Gaussian QIT, Gibbs & bosonic MaxEnt, and massive lattice area law.
- [`DotProduct.QuantumInfo.theorem1_track3_relativistic_qit`](../lean/QuantumInfo/Bridge.lean#L868): Track 3 Unruh $2\pi$-KMS, Reeh–Schlieder cyclicity, and vacuum entanglement harvesting on `DotProduct.momentumFock volume`.
- [`DotProduct.QuantumInfo.theorem1_extended_table1`](../lean/QuantumInfo/Bridge.lean#L457): Paper 1 Table 1 + Track 1.
- [`DotProduct.QuantumInfo.theorem1_full_qit_extension`](../lean/QuantumInfo/Bridge.lean#L878): Paper 1 Table 1 + Track 1 + Track 2 + Track 3 unified on `DotProduct.momentumFock volume`.

## Check the extension

```sh
bash scripts/check-quantum-info.sh
python3 scripts/verify.py
```

## Credits

Built as an additive Lean 4 extension on top of Emad Mostaque's Paper 1 (*A Dot Product Is All You Need*). Directed by Alistair McLean (`@Almclean`), with formalization orchestrated by **Gemini Neon** and the **Hydrogen agent swarm** (Lean `v4.34.1`, standard axioms `[propext, Classical.choice, Quot.sound]` only).
