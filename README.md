# Lab Mouse (Flutter tablette Android)

Application Flutter orientée manipulation animale avec **base SQL locale** et **suivi par cage**.

## Fonctionnalités opérationnelles

- **Paramétrage**
  - Gestion cage (capacité, traitement, fratrie)
  - Gestion souris par cage: poids d’arrivée, sexe, fratrie, traitement principal, traitements multiples, choix gavage #1/#2
  - Métadonnées de date visibles (création / mise à jour)

- **Gavage**
  - Vue **par cage** avec cases à cocher par souris
  - Choix du slot de gavage (#1 ou #2) par souris
  - Enregistrement horodaté des événements

- **Pesée**
  - Saisie des poids par souris, cage par cage
  - Enregistrement horodaté en session

- **Suivi**
  - Courbe d’évolution du poids moyen par cage
  - Liste des derniers événements avec timestamp + payload
  - Export CSV via partage système (possible vers Nextcloud Drive)

## Structure

- `lib/db/app_db.dart` : couche SQL locale via Drift (`drift_flutter`) + export CSV
- `lib/screens/home_screen.dart` : navigation principale
- `lib/screens/settings_screen.dart` / `lib/screens/cage_settings_screen.dart`
- `lib/screens/gavage_cage_screen.dart`
- `lib/screens/weigh_cage_screen.dart`
- `lib/screens/followup_screen.dart`

## Lancer

```bash
flutter pub get
flutter run -d <android_device>
```

## Note build_runner / drift_dev

La couche DB est maintenant en Drift (`@DriftDatabase` + tables). Après `flutter pub get`, lancez bien la génération (`build_runner`) pour créer `app_db.g.dart`.

## Génération Drift

```bash
flutter pub run build_runner build --delete-conflicting-outputs
```
