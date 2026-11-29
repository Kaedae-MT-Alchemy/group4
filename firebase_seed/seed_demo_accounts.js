/*
 * Creates the demo accounts (Auth login + Firestore profile with the role).
 * Safe to run more than once: existing accounts are updated, not duplicated.
 *
 * Needs a service account key from Firebase (see README.md in this folder).
 * NEVER commit serviceAccountKey.json to GitHub.
 */
// Modern firebase-admin imports. The older namespaced style no longer exists
// in current versions of the library.
const { initializeApp, cert } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { getFirestore, FieldValue } = require('firebase-admin/firestore');
const key = require('./serviceAccountKey.json');

initializeApp({ credential: cert(key) });
const auth = getAuth();
const db = getFirestore();

const accounts = [
  {
    email: 'admin@mtalchemy.test', password: 'Admin@2026',
    name: 'Demo Admin', role: 'admin',
    extra: { phone: '+60 12 000 0001', country: 'Malaysia' },
  },
  {
    email: 'trainer@mtalchemy.test', password: 'Trainer@2026',
    name: 'Demo Trainer', role: 'trainer',
    extra: { phone: '+60 12 000 0002', country: 'Malaysia' },
  },
  {
    email: 'learner@mtalchemy.test', password: 'Learner@2026',
    name: 'Demo Learner', role: 'individual',
    extra: {
      firstName: 'Demo', lastName: 'Learner',
      phone: '+60 12 000 0003', country: 'Malaysia',
      preferredLearningAreas: [], emailUpdates: false,
    },
  },
  {
    email: 'employer@mtalchemy.test', password: 'Employer@2026',
    name: 'Demo Employer', role: 'employer',
    extra: {
      phone: '+60 12 000 0004', country: 'Malaysia',
      organizationName: 'Demo Corporation Sdn Bhd',
      registrationNumber: '202601000001',
      industry: 'Technology', employeeCount: '51-200',
    },
  },
  {
    email: 'employee@mtalchemy.test', password: 'Employee@2026',
    name: 'Aisha Rahman', role: 'individual',
    extra: {
      firstName: 'Aisha', lastName: 'Rahman',
      phone: '+60 12 000 0005', country: 'Malaysia',
      preferredLearningAreas: [], emailUpdates: false,
    },
  },
];

async function upsertUser(a) {
  let user;
  try {
    user = await auth.getUserByEmail(a.email);
    await auth.updateUser(user.uid, { password: a.password, displayName: a.name });
  } catch (e) {
    if (e.code !== 'auth/user-not-found') throw e;
    user = await auth.createUser({
      email: a.email, password: a.password, displayName: a.name,
    });
  }
  await db.collection('users').doc(user.uid).set(
    {
      ...a.extra,
      name: a.name,
      email: a.email,
      role: a.role,
      createdAt: FieldValue.serverTimestamp(),
    },
    { merge: true },
  );
  console.log(`OK  ${a.role.padEnd(10)} ${a.email}`);
  return user.uid;
}

(async () => {
  const uids = {};
  for (const a of accounts) uids[a.email] = await upsertUser(a);

  // The employer's employee list contains the demo employee, so the
  // "assign a course -> employee sees it" journey works straight away.
  await db.collection('employees').doc('demo_employee').set({
    organizationId: uids['employer@mtalchemy.test'],
    name: 'Aisha Rahman',
    email: 'employee@mtalchemy.test',
    department: 'Finance',
    jobRole: 'Accountant',
    status: 'Invited',
    uid: '',
    createdAt: FieldValue.serverTimestamp(),
  }, { merge: true });
  console.log('OK  employee record added to the demo employer');
  console.log('\nDone. You can now sign in with the demo accounts.');
  process.exit(0);
})().catch((e) => {
  console.error('FAILED:', e.message);
  process.exit(1);
});
