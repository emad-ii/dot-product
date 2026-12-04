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
import QuantumInfo.Bridge

/-!
# Quantum Information Extensions (Tracks 1–3)

Lean 4 companion extending Emad Mostaque's Paper 1 (*A Dot Product Is All You Need*)
with open-systems quantum information (Track 1), continuous-variable Gaussian QIT and
massive lattice entanglement area law (Track 2), and relativistic QIT — Unruh 2π-KMS,
Reeh–Schlieder cyclicity, and vacuum entanglement harvesting (Track 3).

Directed by Alistair McLean; formalization orchestrated by Gemini Neon with the
Hydrogen agent swarm. Uses Lean 4.34.1 and Mathlib alone, introducing zero additional
physical axioms and leaving all frozen Paper 1 artifacts untouched.
-/
