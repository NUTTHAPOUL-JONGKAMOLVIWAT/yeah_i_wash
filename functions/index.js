const functions = require('firebase-functions');
const admin = require('firebase-admin');
const express = require('express');
const cors = require('cors');
const crypto = require('crypto');
const nodemailer = require('nodemailer');

admin.initializeApp();
const db = admin.firestore();

const app = express();
app.use(cors({ origin: true }));
app.use(express.json());

// Configure nodemailer using environment variables. For production use
// set these as Firebase Function environment config: `firebase functions:config:set smtp.user="..." smtp.pass="..." smtp.host="..."`.
function getTransporter() {
  const user = functions.config().smtp?.user || process.env.SMTP_USER;
  const pass = functions.config().smtp?.pass || process.env.SMTP_PASS;
  const host = functions.config().smtp?.host || process.env.SMTP_HOST || 'smtp.gmail.com';
  const port = functions.config().smtp?.port ? parseInt(functions.config().smtp.port) : 465;
  return nodemailer.createTransport({ host, port, secure: true, auth: { user, pass } });
}

function genCode() {
  return Math.floor(100000 + Math.random() * 900000).toString();
}

app.post('/request-code', async (req, res) => {
  try {
    const { email } = req.body;
    if (!email) return res.status(400).json({ error: 'email required' });

    const code = genCode();
    const hash = crypto.createHash('sha256').update(code).digest('hex');

    await db.collection('emailOtps').doc(email).set({
      hash,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      attempts: 0,
    });

    const transporter = getTransporter();
    const mailOptions = {
      from: functions.config().smtp?.from || process.env.SMTP_FROM || 'no-reply@example.com',
      to: email,
      subject: 'Your verification code',
      text: `รหัสยืนยันของคุณคือ: ${code} (ใช้ได้ 5 นาที)`,
    };

    await transporter.sendMail(mailOptions);
    return res.json({ ok: true });
  } catch (err) {
    console.error(err);
    return res.status(500).json({ error: 'internal' });
  }
});

app.post('/verify-code', async (req, res) => {
  try {
    const { email, code } = req.body;
    if (!email || !code) return res.status(400).json({ error: 'missing' });

    const docRef = db.collection('emailOtps').doc(email);
    const doc = await docRef.get();
    if (!doc.exists) return res.status(400).json({ error: 'no code' });

    const data = doc.data();
    const hash = crypto.createHash('sha256').update(code).digest('hex');
    const created = data.createdAt ? data.createdAt.toDate() : null;
    if (!created || (Date.now() - created.getTime()) > 5 * 60 * 1000) {
      await docRef.delete();
      return res.status(400).json({ error: 'expired' });
    }

    if (hash !== data.hash) {
      await docRef.update({ attempts: (data.attempts || 0) + 1 });
      return res.status(400).json({ error: 'invalid' });
    }

    // Create or get a Firebase Auth user for this email. Use deterministic UID.
    const uid = `email:${email}`;
    try {
      await admin.auth().getUser(uid);
    } catch (e) {
      await admin.auth().createUser({ uid, email, emailVerified: true });
    }

    const customToken = await admin.auth().createCustomToken(uid);
    await docRef.delete();
    return res.json({ token: customToken });
  } catch (err) {
    console.error(err);
    return res.status(500).json({ error: 'internal' });
  }
});

exports.api = functions.https.onRequest(app);
