/// ONE list of SAMPLE YouTube videos for the sample courses.
/// =====================================================================
/// These are public talks chosen because they match the course topics.
/// IMPORTANT (read this):
///  - They are SAMPLE content. Replace them with MT Alchemy's own videos by
///    editing the links below, then use Upskilling > "Staff: reload sample
///    courses" (admin) to write them to Firebase. Or edit any lesson's link in
///    the course editor.
///  - The video IDs were NOT verified by opening them. Open each link once in
///    your browser. If a video is removed, or its owner switched embedding
///    off, the lesson shows a fallback link instead of the player.
/// =====================================================================
///
/// topic                          link
/// ------------------------------ ---------------------------------------
/// Vulnerability and connection   Brene Brown, "The power of vulnerability"
/// Listening                      Julian Treasure, "5 ways to listen better"
/// Mindfulness                    Andy Puddicombe, "All it takes is 10 mindful minutes"
/// Communication                  Julian Treasure, "How to speak so that people want to listen"
/// Leadership                     Simon Sinek, "How great leaders inspire action"
/// Psychological safety           Amy Edmondson, "Building a psychologically safe workplace"
/// Well-being and work            Shawn Achor, "The happy secret to better work"
const _vulnerability = 'https://www.youtube.com/watch?v=iCvmsMzlF7o';
const _listening = 'https://www.youtube.com/watch?v=cSohjlYQI2A';
const _mindfulness = 'https://www.youtube.com/watch?v=qzR62JJCMBQ';
const _speaking = 'https://www.youtube.com/watch?v=eIho2S0ZahI';
const _leadership = 'https://www.youtube.com/watch?v=qp0HIF3SfI4';
const _safety = 'https://www.youtube.com/watch?v=LwZM8vQmRDs';
const _wellbeing = 'https://www.youtube.com/watch?v=fLJsdqxnZb0';

/// Course id -> links used for the first (video) lesson of each module, in
/// order. If a course has more modules than links, the list repeats.
const Map<String, List<String>> kSampleVideoLinks = {
  'emotional-intelligence': [
    _vulnerability,
    _listening,
    _mindfulness,
    _speaking,
    _vulnerability,
  ],
  'leadership-development': [
    _leadership,
    _speaking,
    _listening,
    _safety,
    _leadership,
    _wellbeing,
  ],
  'team-engagement': [
    _safety,
    _speaking,
    _leadership,
    _wellbeing,
  ],
  'workplace-wellbeing': [
    _wellbeing,
    _mindfulness,
    _listening,
    _vulnerability,
  ],
  'effective-communication': [
    _listening,
    _speaking,
    _vulnerability,
    _speaking,
  ],
  'mindfulness-stress': [
    _mindfulness,
    _wellbeing,
    _mindfulness,
  ],
  'conflict-resolution': [
    _listening,
    _safety,
    _vulnerability,
  ],
  'productivity-time-management': [
    _leadership,
    _wellbeing,
    _speaking,
  ],
  'resilience-adaptability': [
    _vulnerability,
    _wellbeing,
    _safety,
  ],
};
