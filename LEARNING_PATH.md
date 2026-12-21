# Learning path: come funziona Potalo

Un percorso per capire l'app codice alla mano, nell'ordine in cui conviene leggerla. Ogni tappa poggia sulla precedente e finisce con una domanda di verifica. Dove aiuta c'è un paragone con React o Flutter.

---

## Tappa 0: il quadro generale (10 minuti)

L'app fa tre cose:

1. Chiede il permesso di accedere alle foto.
2. Analizza la libreria in background.
3. Mostra delle categorie (Duplicates, Screenshots, Similar Photos) da cui l'utente cancella le foto.

Tutto lo stato sta in **un solo posto**, cioè `RootView` più `LibraryAnalyzer`. Le schermate ricevono solo dati e callback, come i "dumb components" in React.

## Tappa 1: avvio e navigazione

📄 [PotaloApp.swift](Potalo/App/PotaloApp.swift) e poi [RootView.swift](Potalo/App/RootView.swift)

Da capire:

- `@main` e `WindowGroup`: è il punto di ingresso, come `main()` in Flutter.
- Lo `switch photoPermission` in `body` decide quale schermata mostrare. Il pattern è lo stesso del routing condizionale in React.
- `@State`: lo stato che appartiene alla view. Nota che anche `analyzer` è un `@State`, così SwiftUI lo tiene vivo tra un ridisegno e l'altro.
- `NavigationStack(path:)` con `.navigationDestination(for:)`: navigare significa aggiungere un elemento a un array (`navigationPath.append(...)`). `CategoryType` è Hashable in automatico perché è un enum senza valori associati.
- I due `.task { }` sul `NavigationStack`. Partono quando la view compare e vengono **cancellati** quando scompare. Fanno la parte di un `useEffect` con cleanup.
- L'`.alert` con un `Binding` costruito a mano: ti mostra cosa sia davvero un `Binding`, cioè una coppia get/set.

✅ **Verifica:** perché `.task { await analyzer.analyze() }` è attaccato al `NavigationStack` e non a `HomeView`?

## Tappa 2: i modelli, cioè la forma dei dati

📄 [PhotoAsset.swift](Potalo/Shared/Models/PhotoAsset.swift), [PhotoGroup.swift](Potalo/Shared/Models/PhotoGroup.swift), [LibraryAnalysis.swift](Potalo/Features/Home/Models/LibraryAnalysis.swift), [AnalysisStatus.swift](Potalo/Features/Home/Models/AnalysisStatus.swift), [AnalysisCategory.swift](Potalo/Features/Home/Models/AnalysisCategory.swift)

Da capire:

- `struct` è un **tipo valore**: modificarlo vuol dire riassegnarlo, un po' come l'immutabilità in React.
- Gli **enum con valori associati** (`.inProgress(analysedCount:totalCount:)`): sono l'equivalente delle sealed class di Dart.
- I protocolli `Identifiable`, `Hashable` e `Sendable`. `Sendable` vuol dire "può passare da un thread all'altro senza rischi".
- Le computed property (`best`, `others`, `recoverableBytes`, `totalBytes`).
- `PhotoGroup.removing(_:)` restituisce `nil` se rimangono meno di 2 foto, perché a quel punto il gruppo sparisce.
- Le `extension` con `samples` servono solo per le preview.

✅ **Verifica:** perché `PhotoAsset` non tiene dentro il `PHAsset` ma solo `id`, data e dimensione?

## Tappa 3: le schermate (UI pura)

Comincia dalla Home: [HomeView.swift](Potalo/Features/Home/HomeView.swift). Poi passa ai suoi componenti in [Features/Home/Components/](Potalo/Features/Home/Components), infine a [ScreenshotsView.swift](Potalo/Features/Screenshots/ScreenshotsView.swift) e [PhotoGroupsView.swift](Potalo/Features/PhotoGroups/PhotoGroupsView.swift).

Da capire:

- `@ViewBuilder` e lo `switch` dentro `content` in `HomeView`: un ramo per ciascuno dei 5 stati. Per vederli, apri le 5 `#Preview` nel canvas di Xcode.
- `LazyVGrid` con `Section` e header: crea solo le celle che sono a schermo, come `ListView.builder` in Flutter.
- `.safeAreaInset(edge: .bottom)` per la barra fluttuante, `.overlay` per lo stato vuoto.
- **Il trucco della selezione.** `ScreenshotsView` salva le foto *deselezionate*, perché all'inizio sono tutte selezionate. `PhotoGroupsView` salva quelle *toccate* e calcola la selezione con uno XOR tra due Bool (`selectedByDefault != toggledIDs.contains(photo.id)` in `isSelected`). Questo è il pezzo più ingegnoso di tutta la UI.
- Callback `async` (`onDeleteClick: (...) async -> Void`): la view aspetta che finisca, così nel frattempo il bottone mostra lo spinner.
- `@Environment(\.dismiss)`, `ContentUnavailableView`, il testo con `inflect: true` per i plurali automatici, `.formatted(.byteCount(...))`.
- Componenti condivisi: [SelectionBarView.swift](Potalo/Shared/Components/SelectionBarView.swift) (con `.glassEffect`) e [SelectablePhotoCellView.swift](Potalo/Shared/Components/SelectablePhotoCellView.swift).

✅ **Verifica:** cosa succede alla selezione dopo una cancellazione, in `ScreenshotsView` e in `PhotoGroupsView`? Perché le due schermate si comportano in modo diverso?

## Tappa 4: concorrenza in Swift 6 (la più importante)

Ti serve prima di leggere i servizi. Per impostazione predefinita, in questo progetto **tutto gira sul MainActor**, cioè sul thread della UI.

Da capire:

- `nonisolated`: "questo codice non è legato al MainActor". Lo trovi sui servizi e su `PhotoAsset`.
- `@concurrent`: "esegui questa funzione async **fuori** dal main thread". Si usa per il lavoro pesante, come in `ScreenshotScanner.scan()`.
- `@MainActor @Sendable (Int) -> Void`: è la callback di progresso. Viene chiamata dal background ma gira sul main, per questo serve `await onProgress(index)`.
- `Task { }`, `Task.isCancelled` e la cancellazione cooperativa: i loop controllano `isCancelled` da soli.
- `withCheckedContinuation`: trasforma un'API a callback in `async`, come `new Promise(resolve => ...)`. Lo trovi in `loadImage` di [AssetThumbnailView.swift](Potalo/Shared/Components/AssetThumbnailView.swift).
- `AsyncStream` con `for await`: come uno `Stream` in Dart.

✅ **Verifica:** se togliessi `@concurrent` da `ScreenshotScanner.scan()`, cosa vedrebbe l'utente su una libreria di 20.000 foto?

## Tappa 5: il cervello, `LibraryAnalyzer`

📄 [LibraryAnalyzer.swift](Potalo/Services/LibraryAnalyzer.swift)

Da capire:

- `@Observable`: le view che leggono `analysis` si ridisegnano da sole quando cambia. È simile a un ChangeNotifier o MobX, senza boilerplate. `@ObservationIgnored` invece serve per lo stato interno che non deve causare ridisegni.
- `private(set)`: dall'esterno la proprietà si legge ma non si scrive.
- **Il flusso di `scanLibrary`**: conta le foto, poi scansiona screenshot, duplicati e foto simili, chiamando `rebuildCategories()` dopo ognuno. In questo modo i risultati compaiono un pezzo alla volta.
- **Un solo scan alla volta** (`scan(showsProgress:)`): con `isScanning` e `needsAnotherScan`, una modifica che arriva durante uno scan non va persa.
- Le **cache** (`hashes`, `similarCache`): dopo una modifica alla libreria non ricalcola tutto da capo.
- `deletePhotos` aggiorna i risultati subito, senza aspettare lo scan successivo.
- Il commento "No `await` between these lines" alla fine di `scanLibrary`: senza `await` in mezzo, la UI non può vedere uno stato aggiornato a metà.

✅ **Verifica:** scrivi su carta la sequenza di valori che `analysis.status` assume dal primo avvio fino a "Analysis complete".

## Tappa 6: PhotoKit, cioè parlare con la libreria foto

📄 [ScreenshotScanner.swift](Potalo/Services/ScreenshotScanner.swift), poi [PhotoAsset+PhotoKit.swift](Potalo/Services/PhotoAsset+PhotoKit.swift), [AssetThumbnailView.swift](Potalo/Shared/Components/AssetThumbnailView.swift), [PhotoDeleter.swift](Potalo/Services/PhotoDeleter.swift) e [PhotoLibraryChanges.swift](Potalo/Services/PhotoLibraryChanges.swift)

Da capire:

- I permessi: `PHPhotoLibrary.authorizationStatus` e `requestAuthorization`, con gli stati `.limited` e `.authorized`.
- `PHAsset.fetchAssets` con `NSPredicate` e la bitmask `mediaSubtypes`, che indica se una foto è uno screenshot.
- `PHAssetResource`: il file originale e la sua dimensione, letta con la chiave non documentata `"fileSize"`.
- `PHImageManager.requestImage`: le miniature, con `isNetworkAccessAllowed` attivo per le foto che sono solo su iCloud.
- `performChanges` con `deleteAssets`: iOS mostra un suo alert di conferma, e se l'utente annulla arriva l'errore `.userCancelled`.
- L'observer in stile delegate (una sottoclasse di `NSObject`) trasformato in `AsyncStream`, con `onTermination` per de-registrarlo.

✅ **Verifica:** cancella una foto dall'app Foto mentre Potalo è aperta. Seguendo il codice, quale catena di chiamate aggiorna la Home?

## Tappa 7: gli algoritmi

**Duplicati:** 📄 [DuplicateScanner.swift](Potalo/Services/DuplicateScanner.swift)

- Prima si raggruppa per dimensione del file (veloce), poi si calcola lo SHA-256 solo per le foto che hanno la stessa dimensione di un'altra (lento).
- Il file viene letto a pezzi con `ChunkHasher`, così non finisce tutto in memoria. Il commento spiega perché la classe è `@unchecked Sendable`.
- Nei duplicati la foto da tenere è la più vecchia.

**Foto simili:** 📄 [SimilarPhotoScanner.swift](Potalo/Services/SimilarPhotoScanner.swift)

- La **feature print** di Vision è un vettore che descrive l'immagine. La distanza tra due vettori misura quanto si somigliano.
- Le foto vengono ordinate per data. Una foto entra nel gruppo se è stata scattata entro 60 secondi, ha lo stesso orientamento ed è simile a **tutte** le foto del gruppo, non a una sola (`allSatisfy`).
- Il punteggio estetico di Vision sceglie la foto da tenere, e viene calcolato solo sulle foto raggruppate perché è lento.
- `maxDistance = 0.4` è un valore trovato per tentativi. Nella console di Xcode, in Debug, vedi le distanze stampate.

✅ **Verifica finale:** spiega a voce perché una foto che è un duplicato non compare anche tra le simili (vedi `duplicateCopies` in `LibraryAnalyzer.scanLibrary`).

---

## Consiglio pratico

Per ogni tappa, metti un breakpoint (o un `print`) nel punto chiave e lancia l'app nel simulatore con qualche foto e screenshot. Vedere `analysis.status` cambiare dal vivo chiarisce più di qualunque lettura.
