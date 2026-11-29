import 'course_models.dart';
import 'lesson_content.dart';
import 'sample_videos.dart';

/// Sample courses so the platform has content on day one.
/// IMPORTANT: module titles, lesson text, prices and instructor are
/// PLACEHOLDERS. Replace with MT Alchemy's real course content.
List<Course> sampleCourses() => _withVideos(_sampleCoursesRaw());

/// Puts a YouTube link on the first lesson of every module (video lessons).
/// The links live in ONE list: lib/learning/sample_videos.dart
List<Course> _withVideos(List<Course> courses) {
  return [
    for (final c in courses)
      c.copyWith(
        modules: [
          for (var m = 0; m < c.modules.length; m++)
            CourseModule(
              title: c.modules[m].title,
              lessons: [
                for (var l = 0; l < c.modules[m].lessons.length; l++)
                  _linked(c, m, l),
              ],
            ),
        ],
      ),
  ];
}

Lesson _linked(Course c, int m, int l) {
  final lesson = c.modules[m].lessons[l];
  final links = kSampleVideoLinks[c.id];
  if (lesson.type != 'video' || links == null || links.isEmpty) return lesson;
  return Lesson(
    title: lesson.title,
    type: 'video',
    body: lesson.body,
    url: links[m % links.length],
    minutes: lesson.minutes,
  );
}

List<Course> _sampleCoursesRaw() {
  // Every lesson gets its written text from lesson_content.dart. Only the
  // first lesson of each module is a video; all other lessons are text, so
  // nothing depends on a file that has not been uploaded.
  List<Lesson> lessons(String courseId, List<String> titles,
      {Map<String, String> types = const {}}) {
    return [
      for (var i = 0; i < titles.length; i++)
        Lesson(
          title: titles[i],
          type: i == 0 ? 'video' : 'text',
          body: lessonContentFor(courseId, titles[i]),
          minutes: i == 0 ? 12 : 8,
        ),
    ];
  }

  const instructor = 'Mabel Tan KH';

  return [
    Course(
      id: 'emotional-intelligence',
      title: 'Emotional Intelligence',
      category: 'People Skills',
      description:
          'Understand yourself, connect with others and lead with awareness.',
      about:
          'A practical course on building self-awareness, managing emotions and strengthening relationships at work and in life.',
      instructor: instructor,
      level: 'Beginner',
      durationHours: 5,
      price: 149,
      image: 'assets/images/team_collaboration.png',
      accent: 'purple',
      audience: 'Professionals and individuals who want stronger self-awareness and relationships.',
      objectives: const [
        'Recognise your emotions and their impact on your behaviour.',
        'Respond to pressure with greater calm and clarity.',
        'Listen with empathy and communicate with care.',
        'Build stronger, more trusting relationships.',
      ],
      requirements: const ['No prior experience needed.'],
      modules: [
        CourseModule(title: 'Self-Awareness', lessons: lessons('emotional-intelligence', ['What is Emotional Intelligence?', 'Naming Your Emotions', 'Your Emotional Triggers'])),
        CourseModule(title: 'Self-Regulation', lessons: lessons('emotional-intelligence', ['Pausing Before Reacting', 'Managing Stress', 'Staying Resilient'])),
        CourseModule(title: 'Empathy & Social Awareness', lessons: lessons('emotional-intelligence', ['Understanding Others', 'Active Listening', 'Reading the Room'])),
        CourseModule(title: 'Relationship Management', lessons: lessons('emotional-intelligence', ['Clear Communication', 'Handling Conflict', 'Giving Feedback'])),
        CourseModule(title: 'Putting EQ into Practice', lessons: lessons('emotional-intelligence', ['Your EQ Action Plan', 'Daily Habits', 'Final Reflection'], types: {'Your EQ Action Plan': 'pdf'})),
      ],
      assessment: Assessment(passingScore: 60, questions: [
        Question.single('Which best describes emotional intelligence?', ['Being the smartest person in the room', 'Recognising and managing your own and others\' emotions', 'Avoiding all strong feelings', 'Always agreeing with others'], 1, explanation: 'Emotional intelligence is the ability to recognise and manage emotions in yourself and others.'),
        Question.trueFalse('Pausing before reacting can help you respond more calmly.', true, explanation: 'A short pause creates space to choose a considered response.'),
        Question.multiple('Which are part of active listening? (select all that apply)', ['Giving the speaker your full attention', 'Planning your reply while they talk', 'Checking you understood', 'Interrupting with advice'], [0, 2], explanation: 'Active listening means paying attention and confirming understanding.'),
        Question.short('Complete the phrase: self-______ is knowing your own emotions and triggers.', ['awareness'], explanation: 'Self-awareness is the foundation of emotional intelligence.'),
      ]),
    ),
    Course(
      id: 'leadership-development',
      title: 'Leadership Development',
      category: 'Leadership',
      description:
          'Build practical leadership habits for real workplace situations.',
      about:
          'This learning experience helps participants strengthen leadership awareness, communication and decision-making through practical activities and reflection.',
      instructor: instructor,
      level: 'Intermediate',
      durationHours: 8,
      price: 249,
      featured: true,
      image: 'assets/images/leadership_discussion.png',
      accent: 'blue',
      audience: 'New and emerging leaders, team leads and managers.',
      objectives: const [
        'Recognise your leadership strengths and development areas.',
        'Communicate with greater clarity, empathy and confidence.',
        'Apply practical leadership behaviours in workplace situations.',
        'Build stronger relationships and more engaged teams.',
      ],
      requirements: const ['Some experience leading or influencing others is helpful.'],
      modules: [
        CourseModule(title: 'Understanding Your Leadership Style', lessons: lessons('leadership-development', ['Introduction to Leadership', 'Discovering Your Leadership Style', 'Strengths and Development Areas', 'Leadership Reflection'])),
        CourseModule(title: 'Communication & Influence', lessons: lessons('leadership-development', ['Effective Communication', 'Active Listening', 'Influencing Others', 'Building Trust', 'Communication Practice'])),
        CourseModule(title: 'Leading Difficult Conversations', lessons: lessons('leadership-development', ['Understanding Difficult Conversations', 'Preparing for Challenging Discussions', 'Managing Emotions', 'Conversation Practice'])),
        CourseModule(title: 'Building High-Trust Teams', lessons: lessons('leadership-development', ['What Makes a High-Trust Team?', 'Team Collaboration', 'Psychological Safety', 'Giving Feedback', 'Team Activity'])),
        CourseModule(title: 'Decision Making & Accountability', lessons: lessons('leadership-development', ['Making Better Decisions', 'Taking Ownership', 'Accountability in Teams', 'Decision-Making Practice'])),
        CourseModule(title: 'From Insight to Impact', lessons: lessons('leadership-development', ['Turning Learning into Action', 'Creating Your Action Plan', 'Final Reflection'], types: {'Creating Your Action Plan': 'pdf'})),
      ],
      assessment: Assessment(passingScore: 60, questions: [
        Question.single('What is one important quality of an effective leader?', ['Avoiding feedback', 'Clear communication', 'Making every decision alone', 'Ignoring team concerns'], 1, explanation: 'Clear communication helps people understand direction and expectations.'),
        Question.single('What does active listening involve?', ['Interrupting to give advice', 'Thinking only about your reply', 'Paying attention and understanding the speaker', 'Changing the subject quickly'], 2, explanation: 'Active listening is about attention and understanding, not preparing your reply.'),
        Question.trueFalse('Leaders build trust by being consistent and accountable.', true, explanation: 'Consistency and accountability show people they can rely on you.'),
        Question.multiple('Which behaviours help build a high-trust team? (select all that apply)', ['Being consistent and accountable', 'Sharing important information openly', 'Avoiding difficult conversations', 'Taking credit for others\' work'], [0, 1], explanation: 'Trust grows through consistency, openness and accountability.'),
        Question.single('What should a leader do after receiving constructive feedback?', ['Reject it immediately', 'Blame the team', 'Ignore it', 'Reflect on it and identify improvements'], 3, explanation: 'Reflecting on feedback turns it into growth.'),
        Question.short('Complete the phrase: a leadership action plan turns learning into ______.', ['action', 'practice'], explanation: 'An action plan turns insight into practical action.'),
      ]),
    ),
    Course(
      id: 'team-engagement',
      title: 'Team Engagement',
      category: 'Team Engagement',
      description: 'Create connected, motivated and collaborative teams.',
      about:
          'Learn what drives engagement and how to build habits that keep teams connected, motivated and collaborating well.',
      instructor: instructor,
      level: 'Beginner',
      durationHours: 4,
      price: 129,
      image: 'assets/images/upskilling_workspace.png',
      accent: 'yellow',
      audience: 'Team leaders, HR practitioners and anyone responsible for team culture.',
      objectives: const [
        'Understand what drives engagement in a team.',
        'Improve communication and collaboration.',
        'Build trust and psychological safety.',
        'Sustain momentum after team activities.',
      ],
      requirements: const ['No prior experience needed.'],
      modules: [
        CourseModule(title: 'What Drives Engagement', lessons: lessons('team-engagement', ['Why Engagement Matters', 'Signs of a Disengaged Team', 'Engagement Drivers'])),
        CourseModule(title: 'Communication in Teams', lessons: lessons('team-engagement', ['Open Communication', 'Team Meetings That Work', 'Feedback Loops'])),
        CourseModule(title: 'Collaboration & Trust', lessons: lessons('team-engagement', ['Building Trust', 'Working Across Differences', 'Team Activity'])),
        CourseModule(title: 'Sustaining Momentum', lessons: lessons('team-engagement', ['Recognition and Celebration', 'Your Team Action Plan', 'Final Reflection'], types: {'Your Team Action Plan': 'pdf'})),
      ],
      assessment: Assessment(passingScore: 60, questions: [
        Question.single('Which is a common sign of a disengaged team?', ['High energy in meetings', 'Low participation and little initiative', 'Frequent knowledge sharing', 'Strong team spirit'], 1, explanation: 'Low participation and initiative often signal disengagement.'),
        Question.trueFalse('Recognition and celebration can help sustain team momentum.', true, explanation: 'Regular recognition keeps people motivated.'),
        Question.multiple('Which help build collaboration? (select all that apply)', ['Open communication', 'Working in silos', 'Shared goals', 'Withholding feedback'], [0, 2], explanation: 'Open communication and shared goals support collaboration.'),
        Question.single('What is the purpose of a team action plan?', ['To avoid goals', 'To turn ideas into agreed actions', 'To replace communication', 'To stop team activities'], 1, explanation: 'A team action plan turns ideas into agreed actions.'),
      ]),
    ),
    Course(
      id: 'workplace-wellbeing',
      title: 'Workplace Well-being',
      category: 'Well-being',
      description:
          'Build healthier habits and create a more supportive workplace.',
      about:
          'Explore stress, burnout and mindfulness, and learn how to build a workplace culture that supports well-being.',
      instructor: instructor,
      level: 'Beginner',
      durationHours: 4,
      price: 99,
      image: 'assets/images/hero_office.png',
      accent: 'green',
      audience: 'Employees, managers and HR teams who care about well-being at work.',
      objectives: const [
        'Recognise early signs of stress and burnout.',
        'Practise simple mindfulness techniques at work.',
        'Set healthy boundaries and routines.',
        'Contribute to a more supportive workplace culture.',
      ],
      requirements: const ['No prior experience needed.'],
      modules: [
        CourseModule(title: 'Understanding Workplace Well-being', lessons: lessons('workplace-wellbeing', ['What Well-being Means at Work', 'The Cost of Ignoring It', 'Your Well-being Check-in'])),
        CourseModule(title: 'Managing Stress and Burnout', lessons: lessons('workplace-wellbeing', ['Recognising Stress', 'Preventing Burnout', 'Recovery Habits'])),
        CourseModule(title: 'Mindfulness at Work', lessons: lessons('workplace-wellbeing', ['Mindful Breathing', 'Mindful Communication', 'Short Resets'], types: {'Mindful Breathing': 'audio'})),
        CourseModule(title: 'Building a Supportive Culture', lessons: lessons('workplace-wellbeing', ['Supporting Colleagues', 'Healthy Boundaries', 'Your Well-being Plan'])),
      ],
      assessment: Assessment(passingScore: 60, questions: [
        Question.single('Which is an early sign of burnout?', ['Constant energy', 'Persistent exhaustion and detachment', 'Improved focus', 'Better sleep'], 1, explanation: 'Persistent exhaustion and detachment are common early signs.'),
        Question.trueFalse('Short mindful breathing breaks can help reset stress at work.', true, explanation: 'Brief resets can lower stress and restore focus.'),
        Question.multiple('Which support a healthier workplace? (select all that apply)', ['Healthy boundaries', 'Supporting colleagues', 'Ignoring workload', 'Regular recovery breaks'], [0, 1, 3], explanation: 'Boundaries, support and recovery all protect well-being.'),
        Question.short('Complete the phrase: setting healthy ______ helps protect your time and energy.', ['boundaries', 'boundary'], explanation: 'Healthy boundaries protect your time and energy.'),
      ]),
    ),
    // ---- more SAMPLE courses (placeholders until MT Alchemy supplies real ones)
    Course(
      id: 'effective-communication',
      title: 'Effective Communication',
      category: 'People Skills',
      description: 'Say what you mean, listen well and be understood at work.',
      about:
          'A practical course on listening, clear messages and presenting your ideas with confidence. (Sample course content.)',
      instructor: instructor,
      level: 'Beginner',
      durationHours: 4,
      price: 129,
      image: 'assets/images/photo_team_meeting_lead.jpg',
      accent: 'purple',
      audience: 'Anyone who wants clearer, calmer conversations at work.',
      objectives: const [
        'Listen to understand, not just to reply.',
        'Structure a clear message.',
        'Prepare for and hold a difficult conversation.',
        'Present ideas with confidence.',
      ],
      requirements: const ['No prior experience needed.'],
      modules: [
        CourseModule(title: 'Listening First', lessons: lessons('effective-communication', ['Why Listening Matters', 'Active Listening in Practice', 'Questions that Open Conversations'])),
        CourseModule(title: 'Clear Messages', lessons: lessons('effective-communication', ['Know Your Point', 'Choosing Simple Words', 'Written Messages and Email'])),
        CourseModule(title: 'Difficult Conversations', lessons: lessons('effective-communication', ['Preparing the Conversation', 'Describing, Not Judging', 'Agreeing the Next Step'])),
        CourseModule(title: 'Presenting with Confidence', lessons: lessons('effective-communication', ['Structuring a Short Talk', 'Calming Your Nerves', 'Handling Questions'])),
      ],
      assessment: Assessment(passingScore: 60, questions: [
        Question.single('What is the main goal of active listening?', ['To prepare your reply', 'To understand the speaker', 'To finish the conversation quickly', 'To correct the speaker'], 1, explanation: 'Active listening aims at understanding the speaker.'),
        Question.trueFalse('Open questions usually invite longer answers than closed questions.', true, explanation: 'Open questions start with words like what, how or why.'),
        Question.multiple('Which help a clear message? (select all that apply)', ['A single main point', 'Long technical jargon', 'Simple words', 'Burying the request at the end'], [0, 2], explanation: 'Clear messages are focused and use simple words.'),
        Question.short('Complete the phrase: describe what you observed, do not ______.', ['judge'], explanation: 'Describing behaviour is less likely to cause defensiveness than judging.'),
      ]),
    ),
    Course(
      id: 'mindfulness-stress',
      title: 'Mindfulness and Stress Management',
      category: 'Well-being',
      description: 'Simple practices to stay calm and focused under pressure.',
      about:
          'Learn what stress does to you and build short daily habits that help you reset. (Sample course content.)',
      instructor: instructor,
      level: 'Beginner',
      durationHours: 3,
      price: 99,
      image: 'assets/images/photo_team_conversation.jpg',
      accent: 'green',
      audience: 'Busy professionals who want healthier ways to handle pressure.',
      objectives: const [
        'Recognise early signs of stress.',
        'Use a short breathing practice between tasks.',
        'Build a realistic daily routine.',
      ],
      requirements: const ['No prior experience needed.'],
      modules: [
        CourseModule(title: 'Understanding Stress', lessons: lessons('mindfulness-stress', ['What Stress Does to You', 'Your Early Warning Signs', 'Stress and Performance'])),
        CourseModule(title: 'Mindful Breathing', lessons: lessons('mindfulness-stress', ['The Two-Minute Reset', 'Noticing Without Judging', 'Mindful Moments at Work'])),
        CourseModule(title: 'Daily Habits', lessons: lessons('mindfulness-stress', ['Sleep, Movement and Breaks', 'Setting Boundaries', 'Your Personal Plan'], types: {'Your Personal Plan': 'pdf'})),
      ],
      assessment: Assessment(passingScore: 60, questions: [
        Question.trueFalse('Short breathing practices can help you reset between tasks.', true, explanation: 'Even two minutes of slow breathing can calm the body.'),
        Question.single('Which is an early sign of stress?', ['Feeling relaxed', 'Trouble concentrating', 'Sleeping deeply', 'Enjoying breaks'], 1, explanation: 'Poor concentration is a common early sign.'),
        Question.multiple('Which support well-being? (select all that apply)', ['Regular breaks', 'Skipping sleep', 'Gentle movement', 'Working without pause'], [0, 2], explanation: 'Breaks and movement help the body recover.'),
        Question.short('Complete the phrase: mindfulness means noticing without ______.', ['judging', 'judgement', 'judgment'], explanation: 'Mindfulness is paying attention without judging.'),
      ]),
    ),
    Course(
      id: 'conflict-resolution',
      title: 'Conflict Resolution at Work',
      category: 'People Skills',
      description: 'Turn disagreements into better decisions and stronger teams.',
      about:
          'A practical look at why conflict happens and how to handle it calmly and fairly. (Sample course content.)',
      instructor: instructor,
      level: 'Intermediate',
      durationHours: 4,
      price: 159,
      image: 'assets/images/photo_partnership_handshake.jpg',
      accent: 'purple',
      audience: 'Team members and managers who deal with disagreement.',
      objectives: const [
        'Spot the causes of conflict early.',
        'Stay calm and curious in a disagreement.',
        'Reach an agreement both sides can accept.',
      ],
      requirements: const ['Some workplace experience is helpful.'],
      modules: [
        CourseModule(title: 'Why Conflict Happens', lessons: lessons('conflict-resolution', ['Common Causes', 'Conflict Styles', 'Your Own Pattern'])),
        CourseModule(title: 'Staying Calm', lessons: lessons('conflict-resolution', ['Managing Your Reaction', 'Listening to the Other Side', 'Finding Shared Goals'])),
        CourseModule(title: 'Reaching Agreement', lessons: lessons('conflict-resolution', ['Generating Options', 'Agreeing and Following Up', 'Repairing Trust'])),
      ],
      assessment: Assessment(passingScore: 60, questions: [
        Question.single('A good first step in a disagreement is to:', ['Prove you are right', 'Understand the other view', 'Avoid the person', 'Escalate immediately'], 1, explanation: 'Understanding the other view lowers tension and reveals shared goals.'),
        Question.trueFalse('Conflict can lead to better decisions when handled well.', true, explanation: 'Different views can improve the outcome if people stay respectful.'),
        Question.multiple('Which help resolve conflict? (select all that apply)', ['Finding shared goals', 'Name-calling', 'Listening carefully', 'Ignoring the issue'], [0, 2], explanation: 'Shared goals and careful listening help.'),
        Question.short('Complete the phrase: focus on the problem, not the ______.', ['person'], explanation: 'Separating the person from the problem keeps the conversation constructive.'),
      ]),
    ),
    Course(
      id: 'productivity-time-management',
      title: 'Productivity and Time Management',
      category: 'Leadership',
      description: 'A free starter course on focus, priorities and planning your week.',
      about:
          'Short lessons on choosing what matters, planning your day and protecting your focus. This sample course is free so you can try enrolment. (Sample course content.)',
      instructor: instructor,
      level: 'Beginner',
      durationHours: 2,
      price: 0,
      image: 'assets/images/photo_training_whiteboard.jpg',
      accent: 'yellow',
      audience: 'Anyone who wants to feel less busy and more effective.',
      objectives: const [
        'Separate urgent from important tasks.',
        'Plan a realistic week.',
        'Protect time for focused work.',
      ],
      requirements: const ['No prior experience needed.'],
      modules: [
        CourseModule(title: 'Priorities', lessons: lessons('productivity-time-management', ['Urgent versus Important', 'Choosing Your Top Three'])),
        CourseModule(title: 'Planning Your Week', lessons: lessons('productivity-time-management', ['Time Blocks', 'Saying No Kindly'])),
        CourseModule(title: 'Staying Focused', lessons: lessons('productivity-time-management', ['Handling Distractions', 'Weekly Review'])),
      ],
      assessment: Assessment(passingScore: 60, questions: [
        Question.single('Which tasks should usually come first?', ['Urgent and important', 'Neither urgent nor important', 'Whatever is easiest', 'Whatever is newest'], 0, explanation: 'Urgent and important tasks deserve attention first.'),
        Question.trueFalse('A short weekly review helps you plan the next week.', true, explanation: 'Reviewing what worked makes planning easier.'),
        Question.multiple('Which protect focus? (select all that apply)', ['Switching off notifications', 'Checking messages constantly', 'Time blocks for deep work', 'Working in noisy multitasking'], [0, 2], explanation: 'Fewer interruptions and planned focus time help.'),
        Question.short('Complete the phrase: choose your top ______ tasks each day.', ['three', '3'], explanation: 'A short list keeps you focused.'),
      ]),
    ),
    Course(
      id: 'resilience-adaptability',
      title: 'Resilience and Adaptability',
      category: 'Well-being',
      description: 'Bounce back from setbacks and adapt to change with confidence.',
      about:
          'Learn how resilient people think, and practise simple habits for staying steady through change. (Sample course content.)',
      instructor: instructor,
      level: 'Beginner',
      durationHours: 4,
      price: 139,
      image: 'assets/images/photo_colleagues_review.jpg',
      accent: 'green',
      audience: 'People facing change at work or in life.',
      objectives: const [
        'Understand what builds resilience.',
        'Reframe setbacks as learning.',
        'Build a support network.',
      ],
      requirements: const ['No prior experience needed.'],
      modules: [
        CourseModule(title: 'What Resilience Is', lessons: lessons('resilience-adaptability', ['Resilience in Daily Life', 'Your Strengths', 'Common Myths'])),
        CourseModule(title: 'Handling Setbacks', lessons: lessons('resilience-adaptability', ['Reframing Failure', 'Learning from Mistakes', 'Staying Steady Under Change'])),
        CourseModule(title: 'Support and Growth', lessons: lessons('resilience-adaptability', ['Asking for Help', 'Building Your Network', 'Your Resilience Plan'], types: {'Your Resilience Plan': 'pdf'})),
      ],
      assessment: Assessment(passingScore: 60, questions: [
        Question.single('Resilient people typically:', ['Never face setbacks', 'Learn from setbacks', 'Avoid change', 'Work alone'], 1, explanation: 'Resilience means recovering and learning, not avoiding difficulty.'),
        Question.trueFalse('Asking for help can be part of being resilient.', true, explanation: 'Support from others strengthens resilience.'),
        Question.multiple('Which help you adapt to change? (select all that apply)', ['Staying curious', 'Refusing to adjust', 'Seeking support', 'Ignoring feedback'], [0, 2], explanation: 'Curiosity and support help.'),
        Question.short('Complete the phrase: see a setback as a chance to ______.', ['learn'], explanation: 'Reframing setbacks as learning builds resilience.'),
      ]),
    ),
  ];
}
