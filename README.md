# stress-strain
Interactive stress strain curve sonification
# Description

An interactive MATLAB `uifigure` prototype for exploring and sonifying tensile stress–strain behavior across selectable material presets. The app links mechanical deformation stages (elastic loading, plastic yielding/hardening, necking, and fracture) to pitch, detuning/overtones, and a fracture transient.

> **Scope Note:** This is an educational and perceptual sonification prototype illustrating mechanical regimes and transitions, not a full constitutive or finite-element material model.

## Key Features

- **Selectable Material Presets:** Compare *Structural Steel*, *Annealed Copper*, *Aluminum 6061*, and *Brittle Cast Iron* with distinct elastic moduli, yield/ultimate strengths, and fracture strains.
- **Interactive `uifigure` Controls:** Switch materials, inspect key properties, play or stop the synchronized audio clip, and view the annotated stress–strain curve.
- **Perceptual Audio Mapping:**
  - **Pitch:** Rises with normalized engineering stress.
  - **Detuning & Overtones:** Grow once plastic deformation begins.
  - **Transient Snap:** Marks the end of the curve at fracture.
