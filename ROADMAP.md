# Potalo: percorso di studio Swift / SwiftUI

**Obiettivo:** un'app iOS che analizza da sola la libreria foto e trova duplicati, screenshot, foto simili e foto venute male, poi ti fa decidere cosa cancellare.
**Perché:** da metà gennaio 2027 lavorerò su un progetto Swift.

## Milestone

- [x] **1. Welcome**: composizione di View e modifier · `@State`
  _Fatta quando:_ la Welcome è completa e "Continue" porta a una Home segnaposto.
- [x] **2. Permesso foto**: `async/await` e `Task` · `enum` (con valori associati) e `switch` · `ForEach` e `Identifiable` (anticipato su richiesta)
  _Fatta quando:_ al primo avvio compare l'alert di sistema; se autorizzi vai alla Home, se neghi vedi "Photo Access Is Off".
- [x] **3. Home "Analysis" con dati finti**: model e computed property · formattazione di numeri e byte (`.formatted`)
  _Fatta quando:_ la Home mostra i 4 stati (in corso o completata, con o senza risultati), con un `#Preview` per ognuno e dati finti, e il totale "X GB" è calcolato dalle categorie.
- [ ] **4. Screenshots veri**: `@Observable` (class) · fetch e miniature con PhotoKit
  _Fatta quando:_ la card Screenshots mostra il numero vero dei tuoi screenshot.
- [ ] **5. Navigazione e griglia Screenshots**: `NavigationStack` · `LazyVGrid` e `Set` per la selezione
  _Fatta quando:_ tocchi la card, vedi la griglia degli screenshot veri, li selezioni e deselezioni, e il contatore si aggiorna.
- [ ] **6. Cancellare**: `confirmationDialog` · `PHPhotoLibrary.performChanges`
  _Fatta quando:_ "Delete" sposta gli screenshot selezionati in "Eliminati di recente", e la Home si aggiorna.
- [ ] **7. Duplicates**: `Hashable` e `Dictionary(grouping:)` · `@MainActor` per il progresso
  _Fatta quando:_ la scansione avanza nella card di progresso, e la schermata Duplicates mostra i gruppi, cancellabili.
- [ ] **8. Similar Photos con Vision**: framework Vision · `throws` e `try`
  _Fatta quando:_ la card e la schermata Similar Photos funzionano con dati veri.
- [ ] **9. I risultati restano salvati**: SwiftData `@Model` e `@Query`
  _Fatta quando:_ riaprendo l'app non riparte tutto da zero.
- [ ] **10. Illustrazione della Welcome**: `ZStack` con `.offset` e `.rotationEffect` · `.overlay`
  _Fatta quando:_ sopra il titolo ci sono le tre card sovrapposte, costruite con un componente riutilizzabile.
- [ ] **11. Welcome animata**: animazioni con `withAnimation` e `.animation` · `phaseAnimator` / `keyframeAnimator`
  _Fatta quando:_ le card laterali scivolano al centro e svaniscono, la card migliore si ingrandisce e compare la spunta, in loop; testi e righe entrano dal basso al caricamento.

## Idee per il futuro

- Bad Shots (sfocate, mosse, scure) con Vision
- Review gruppo per gruppo con swipe (gesture) e Undo
- Filtro "Show Photos From" per periodo o album
- Scansione in background durante la ricarica
- Stati "Scanning…" / "Waiting…" del primo avvio
- Aggiornare il permesso al ritorno dalle Impostazioni (`scenePhase`)
- Icona dell'app
- Versione macOS
