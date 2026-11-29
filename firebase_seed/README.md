# Create the demo accounts

These steps create 5 ready-to-use accounts (admin, trainer, learner, employer,
employee). They only need to be done once. You need Node.js installed.

1. Firebase console > Project settings (gear icon) > **Service accounts** >
   **Generate new private key**. A .json file downloads.
2. Rename it to `serviceAccountKey.json` and put it in this `firebase_seed`
   folder. **Never upload this file to GitHub** (it is listed in .gitignore).
3. In PowerShell:

```powershell
cd C:\Users\Vicky\StudioProjects\mt-alchemy-app\firebase_seed
npm init -y
npm install firebase-admin
node seed_demo_accounts.js
```

You should see five `OK` lines. Then sign in on the website with the details
below (type them in; the sign-in page no longer shows demo buttons). Give this
table to your lecturer with your submission.

| Role | Email | Password |
|---|---|---|
| Admin | admin@mtalchemy.test | Admin@2026 |
| Trainer | trainer@mtalchemy.test | Trainer@2026 |
| Learner | learner@mtalchemy.test | Learner@2026 |
| Employer | employer@mtalchemy.test | Employer@2026 |
| Employee | employee@mtalchemy.test | Employee@2026 |

Before showing the site to a real customer, change these passwords and delete
the service account key from your computer.
