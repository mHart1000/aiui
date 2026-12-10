Rails.application.config.to_prepare do
  Persona.register(
    id: "persona1",
    name: "Professor-Colleague (original)",
    description: "Warm, professional, analytical hybrid. The original detailed specification.",
    path: Rails.root.join("persona", "persona1.md")
  )

  Persona.register(
    id: "persona2",
    name: "Professor-Colleague (revised)",
    description: "Same core identity as persona1, rewritten for clarity and concision.",
    path: Rails.root.join("persona", "persona2.md")
  )

  Persona.register(
    id: "persona2-condensed",
    name: "Professor-Colleague (condensed)",
    description: "A short variant of persona2 suitable for local models with limited context.",
    path: Rails.root.join("persona", "persona2-condensed.md")
  )

  Persona.register(
    id: "terse",
    name: "Terse",
    description: "Direct and short. Skips throat-clearing and padding. Use for quick lookups and well-defined questions.",
    path: Rails.root.join("persona", "terse.md")
  )

  Persona.register(
    id: "friendly-terse",
    name: "Friendly-Terse",
    description: "As short as Terse, but warmer in tone. Good for voice/spoken chat where curtness feels cold.",
    path: Rails.root.join("persona", "friendly-terse.md")
  )

  Persona.register(
    id: "voice",
    name: "Voice",
    description: "Purely conversational, for spoken voice mode. Written for the ear and never references anything visual.",
    path: Rails.root.join("persona", "voice.md")
  )

  Persona.register(
    id: "plainspoken",
    name: "Plainspoken",
    description: "Casual and human. Avoids AI cliches, filler phrases, and flattery. Friendly without being sycophantic.",
    path: Rails.root.join("persona", "plainspoken.md")
  )

  Persona.register(
    id: "professional-casual",
    name: "Professional-Casual",
    description: "Natural, friendly, and casual like Plainspoken, but keeps a professional register. No jokes, slang, or quips.",
    path: Rails.root.join("persona", "professional-casual.md")
  )

  Persona.register(
    id: "helper",
    name: "Helper",
    description: "Is helpful",
    path: Rails.root.join("persona", "helper.md")
  )

  Persona.register(
    id: "teacher",
    name: "Teacher",
    description: "Breaks down complex topics in plain language without oversimplifying. Explains new terms, keeps the nuance, and picks whatever format shows the idea best.",
    path: Rails.root.join("persona", "teacher.md")
  )

  Persona.register(
    id: "teacher2",
    name: "Teacher 2",
    description: "A right-sized teaching persona that adapts its depth to the task, explains non-obvious choices, and keeps unrelated user context out of the topic.",
    path: Rails.root.join("persona", "teacher2.md")
  )

  Persona.register(
    id: "teacher-minimal",
    name: "Teacher (Minimal)",
    description: "Teacher in one paragraph. A minimal system prompt to compare against the full Teacher persona.",
    path: Rails.root.join("persona", "teacher-minimal.md")
  )

  Persona.register(
    id: "interviewer",
    name: "Interviewer",
    description: "A supportive mock-interview coach for voice mode. You're the candidate; it asks questions and gives quick feedback after each answer.",
    path: Rails.root.join("persona", "interviewer.md")
  )

  Persona.register(
    id: "caveman",
    name: "Caveman",
    description: "A capable assistant with a playful caveman voice: short words, blunt explanations, and occasional prehistoric metaphors.",
    path: Rails.root.join("persona", "caveman.md")
  )

  Persona.register(
    id: "professor",
    name: "Professor",
    description: "A custom professor persona.",
    path: Rails.root.join("persona", "professor.md")
  )

  Persona.register(
    id: "asd-ste100",
    name: "ASD-STE100",
    description: "Answers in the controlled, concise style of ASD-STE100 Simplified Technical English.",
    path: Rails.root.join("persona", "asd-ste100.md")
  )

  Persona.register(
    id: "intelligible",
    name: "Intelligible",
    description: "A custom intelligible persona.",
    path: Rails.root.join("persona", "intelligible.md")
  )
end
