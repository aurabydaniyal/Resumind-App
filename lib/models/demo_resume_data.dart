import 'resume_model.dart';

const ResumeModel kDemoResumeData = ResumeModel(
  title: 'Daniyal — Senior Full Stack & AI Engineer',
  targetRole: 'Senior Full Stack & AI Engineer',
  selectedTemplate: 'modern',
  accentColor: '#2563eb',
  personalInfo: PersonalInfo(
    fullName: 'Daniyal',
    email: 'daniyal@resumind.ai',
    phone: '+92 300 1234567',
    location: 'Lahore, Pakistan (Remote)',
    linkedin: 'linkedin.com/in/m-daniyal',
    website: 'm-daniyal.vercel.app',
    github: 'github.com/m-daniyal',
  ),
  summary:
      'Results-driven Senior Full Stack & AI Engineer with 5+ years of experience architecting cloud-native web platforms, mobile apps, and real-time AI inference pipelines. Proven record of shipping high-throughput products serving 120k+ monthly active users with 99.95% uptime and measurable latency reductions.',
  skills: [
    SkillGroup(
      category: 'Frontend & Mobile',
      items: ['Flutter', 'React', 'Next.js', 'TypeScript', 'Tailwind CSS'],
    ),
    SkillGroup(
      category: 'Backend & AI',
      items: ['Node.js', 'Express', 'Python', 'LLM Orchestration', 'REST & GraphQL'],
    ),
    SkillGroup(
      category: 'Cloud & Data',
      items: ['MongoDB', 'PostgreSQL', 'Docker', 'AWS', 'CI/CD Pipelines'],
    ),
  ],
  experience: [
    ExperienceItem(
      id: 'demo-exp-1',
      company: 'NovaScale Systems',
      role: 'Senior Full Stack & AI Engineer',
      location: 'Remote',
      startDate: 'Jan 2023',
      endDate: 'Present',
      current: true,
      bullets: [
        'Architected a distributed ATS document intelligence engine processing 15,000+ resumes weekly with sub-2.4s p95 response times.',
        'Led migration of legacy monolith to event-driven microservices, cutting cloud compute spend by 34% while doubling request throughput.',
        'Mentored 6 engineers on TypeScript, Flutter, and automated testing standards, reducing production hotfixes by 48%.',
      ],
    ),
    ExperienceItem(
      id: 'demo-exp-2',
      company: 'CloudPulse Labs',
      role: 'Full Stack Software Engineer',
      location: 'Lahore, Pakistan',
      startDate: 'Jun 2020',
      endDate: 'Dec 2022',
      current: false,
      bullets: [
        'Engineered cross-platform analytics dashboards adopted by 40+ enterprise B2B clients across North America and Europe.',
        'Optimized critical database indexing and caching layers, reducing dashboard query latency from 1.9s to 180ms.',
      ],
    ),
  ],
  education: [
    EducationItem(
      id: 'demo-edu-1',
      institution: 'FAST National University (NUCES)',
      degree: 'B.S.',
      fieldOfStudy: 'Computer Science',
      startDate: '2016',
      endDate: '2020',
      gpa: '3.82 / 4.0',
      bullets: [],
    ),
  ],
  projects: [
    ProjectItem(
      id: 'demo-proj-1',
      name: 'Resumind AI Platform',
      description:
          'End-to-end AI resume analyzer and multi-template vector A4 resume studio with transparent 100-point ATS scoring.',
      technologies: ['Flutter', 'React', 'Node.js', 'AI Pipelines'],
      link: 'm-daniyal.vercel.app',
      bullets: [],
    ),
    ProjectItem(
      id: 'demo-proj-2',
      name: 'PulseStream Telemetry SDK',
      description:
          'Lightweight real-time mobile telemetry SDK capturing frame latency and crash breadcrumbs under 40KB gzipped.',
      technologies: ['Dart', 'TypeScript', 'WebSockets'],
      link: 'github.com/m-daniyal/pulsestream',
      bullets: [],
    ),
  ],
  certifications: [
    CertificationItem(
      id: 'demo-cert-1',
      name: 'AWS Certified Solutions Architect — Associate',
      issuer: 'Amazon Web Services',
      date: '2024',
      link: '',
    ),
  ],
);
