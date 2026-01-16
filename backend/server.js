const express = require('express');
const mongoose = require('mongoose');
const cors = require('cors');
const bodyParser = require('body-parser');

const app = express();
app.use(cors());
app.use(bodyParser.json());

// 1. Connect to MongoDB
mongoose.connect('mongodb+srv://mayank:Mayank%40123@cluster0.7vjmx5a.mongodb.net/?retryWrites=true&w=majority&appName=Cluster0')
  .then(() => console.log('MongoDB Connected'))
  .catch(err => console.log(err));

// 2. Define Schemas
const WorkoutSchema = new mongoose.Schema({
  type: String,
  startTime: String,
  endTime: String,
  totalDuration: String,
  calories: Number,
  steps: Number,
  distance: Number,
  avgHeartRate: Number,
  peakHeartRate: Number,
  avgSpeed: Number
});

const HealthSchema = new mongoose.Schema({
  userId: { type: String, required: true },
  date: { type: String, required: true },
  steps: { type: Number, default: 0 },
  calories: { type: Number, default: 0 },
  distance: { type: Number, default: 0 },
  speed: { type: Number, default: 0 },
  activityMinutes: { type: Number, default: 0 },
  workouts: [WorkoutSchema],
  lastSynced: { type: Date, default: Date.now }
});

// --- CRITICAL FIX IS HERE ---
// You must define this variable BEFORE using it in the route below.
const HealthData = mongoose.model('HealthData', HealthSchema);
// ----------------------------

// 3. The Sync Endpoint
app.post('/api/sync', async (req, res) => {
  console.log("--- SYNC REQUEST RECEIVED ---");

  try {
    const { userId, date, steps, calories, distance, speed, activityMinutes, workouts } = req.body;

    // We use the 'HealthData' variable here.
    // If the line above is missing, this crashes with "HealthData is not defined"
    const data = await HealthData.findOneAndUpdate(
      { userId, date },
      {
        steps,
        calories,
        distance,
        speed,
        activityMinutes,
        workouts,
        lastSynced: new Date()
      },
      { new: true, upsert: true } // Create if doesn't exist, Update if it does
    );

    console.log(`✅ DATA SAVED for ${date}`);
    res.status(200).json({ success: true, data });

  } catch (err) {
    console.log("❌ SERVER ERROR:", err.message);
    res.status(500).json({ success: false, error: err.message });
  }
});

// 4. Start Server
const PORT = 3000;
app.listen(PORT, '0.0.0.0', () => console.log(`Server running on port ${PORT}`));