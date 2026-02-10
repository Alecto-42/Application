# Architecture cible (Flutter)

## Objectif produit

Construire une application tablette Android pour:
- planifier les pesées bi-hebdomadaires,
- gérer les gavages quotidiens selon traitement,
- piloter les sessions cage par cage,
- suivre les résultats pondéraux.

## Écrans clés

1. **Plan**
   - Liste journalière des manipulations.
   - Filtre par étude/groupe/cage.
2. **Session cage**
   - Saisie guidée (poids, dose, volume).
   - Validation et traçabilité opérateur.
3. **Résultats**
   - Courbes de poids par cage/groupe.
   - Alertes (perte > seuil).

## Domaine minimal

- `Study`
- `Cage`
- `Mouse`
- `Treatment`
- `ManipulationTask`
- `WeightRecord`
- `GavageRecord`

## Technique Flutter recommandée

- `MaterialApp` + `NavigationRail` (tablette)
- State management: `Riverpod` (ou BLoC selon préférence équipe)
- Stockage local: `drift`/`sqflite`
- Sync différée: API REST + file d'upload
- Graphiques: `fl_chart` ou painter custom

## Qualité / conformité

- Horodatage + identifiant opérateur sur chaque action
- Gestion des valeurs hors seuil
- Historique des modifications
- Export et archivage
