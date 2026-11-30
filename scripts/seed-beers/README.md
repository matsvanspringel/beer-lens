# Bierdataset seeden

Zet de 10 bieren uit `beers.json` in de Firestore-collectie `beers` van het project `beerlens-z07vu`.
De security rules laten geen schrijfacties op `beers` toe vanuit de app; dit script gebruikt de Admin SDK.

1. Firebase console → Projectinstellingen → Serviceaccounts → **Nieuwe privésleutel genereren**.
   Bewaar het bestand als `scripts/seed-beers/serviceAccount.json` (staat in `.gitignore`, nooit committen).
2. In deze map:

```powershell
npm install
$env:GOOGLE_APPLICATION_CREDENTIALS = "$PWD\serviceAccount.json"
npm run seed
```

Het script valideert eerst de dataset (id's, kleuren, smaakprofiel 0–5) en schrijft daarna alles in één batch.
Opnieuw draaien overschrijft de bestaande bieren met de inhoud van `beers.json`.

Het `id` van elk bier moet exact gelijk zijn aan de naam van het image target in de Vuforia-database.
