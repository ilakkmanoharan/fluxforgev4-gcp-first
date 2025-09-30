import db from '../../lib/firestore';

export default async function handler(req, res) {
  try {
    const docRef = db.collection('testCollection').doc('testDoc');
    await docRef.set({ message: 'Hello Firestore!' });
    const docSnap = await docRef.get();
    res.status(200).json({ data: docSnap.data() });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
}
