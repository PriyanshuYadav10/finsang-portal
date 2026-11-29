/* Course content for the Entrepreneurship track, written from the Entrepreneurship Development Programme booklet. */
const EM = [
  ['Entrepreneurship Fundamentals', 'Learn what entrepreneurship is and how founders think.', [
    ['Meaning and importance of entrepreneurship', 'Entrepreneurship is identifying a real problem, developing a useful solution and building a sustainable business around it. It creates jobs, products and services, and moves ideas into practical action.'],
    ['Entrepreneurial mindset, initiative and calculated risk', 'Founders take initiative, learn from feedback and take calculated risks: they test small before investing heavily and decide using evidence, not hope.'],
    ['Types of businesses and startup ecosystem', 'Businesses range from sole proprietorships and family businesses to startups. The startup ecosystem includes founders, customers, mentors, incubators, banks, investors and government schemes.'],
    ['Common reasons startups succeed or fail', 'Startups often fail from no real customer need, running out of cash, weak teams or poor execution. They succeed by solving a real problem, learning quickly from customers and managing cash carefully.']]],
  ['Problem Discovery & Idea Validation', 'Find a real customer problem and test it before building anything big.', [
    ['Identifying customer problems and unmet needs', 'Look for frustrations, workarounds and things people already pay money or time to solve. A good idea starts with a problem you can describe clearly.'],
    ['Customer interviews, surveys and observation', 'Talk to potential customers before investing heavily. Ask open questions about past behaviour, run short surveys and observe how people solve the problem today.'],
    ['Creating and testing problem-solution hypotheses', 'Write your assumptions as testable statements ("Students struggle with X; they would use Y") and design small tests to prove or disprove each one.'],
    ['Minimum Viable Product (MVP) and feedback loops', 'An MVP is a small version of your solution that real users can try. Build it, measure the response, learn and improve in short loops.']]],
  ['Market Research & Competitor Analysis', 'Understand your customers, competitors and the size of the opportunity.', [
    ['Defining target customers and customer personas', 'Describe who your customer is: needs, behaviour, budget and where to reach them. Personas must come from real research, not guesses.'],
    ['Primary and secondary market research', 'Primary research is data you collect yourself (interviews, surveys). Secondary research uses existing public information such as reports, industry data and competitor websites.'],
    ['Competitor mapping and differentiation', 'List direct and indirect alternatives, compare price, features and customer experience, and decide how your business is clearly different and better for a specific customer.'],
    ['Estimating market opportunity and demand', 'Estimate how many customers could buy, how often and at what price, using realistic assumptions. A bottom-up estimate from real customer counts is more reliable than a big top-down number.']]],
  ['Business Model & Strategy', 'Choose how the business creates, delivers and captures value.', [
    ['Business Model Canvas', 'The Business Model Canvas maps customer segments, value proposition, channels, customer relationships, revenue streams, key resources, key activities, key partners and cost structure on one page.'],
    ['B2B, B2C, D2C, subscription and marketplace models', 'B2B sells to businesses, B2C to consumers, D2C sells directly without middlemen, subscriptions earn recurring revenue and marketplaces connect buyers and sellers. Each has different costs and growth patterns.'],
    ['Value proposition and revenue streams', 'A value proposition says why the customer should choose you. Revenue streams show how you earn: sales, subscriptions, fees, commissions or services.'],
    ['SWOT analysis and strategic priorities', 'SWOT lists strengths, weaknesses, opportunities and threats. Use it to choose a few strategic priorities and say no to distractions.']]],
  ['Business Plan & Go-to-Market', 'Turn the idea into a structured plan and a launch strategy.', [
    ['Business plan structure and executive summary', 'A business plan covers the problem, solution, market, model, marketing, operations, team and finances. The executive summary gives the whole story in one page.'],
    ['Product or service positioning', 'Positioning is the place your offer holds in the customer\'s mind: who it is for, what it does and why it is better than alternatives.'],
    ['Launch strategy, channels and partnerships', 'Choose how you will reach the first customers: online channels, local networks, partners or events. Partnerships can give access to customers and resources faster.'],
    ['Milestones, resources and operating plan', 'Break the plan into milestones with owners, deadlines, budgets and the people, tools and money needed to deliver them.']]],
  ['Finance, Pricing & Unit Economics', 'Understand costs, pricing and whether the business can make money.', [
    ['Startup cost and budget planning', 'List one-time setup costs and monthly running costs, add a buffer, and plan how to fund them. Never launch without knowing your cash needs.'],
    ['Revenue, expenses, profit and cash flow', 'Revenue is money earned, expenses are money spent, profit is the difference. Cash flow tracks when money actually comes in and goes out; a profitable business can still run out of cash.'],
    ['Pricing methods and contribution margin', 'Price using cost-plus, competitor and value-based methods. Contribution margin is price minus variable cost per unit, the amount each sale adds towards fixed costs and profit.'],
    ['Break-even analysis and basic financial projections', 'Break-even units = fixed costs ÷ contribution per unit. Build simple monthly projections for sales, costs and cash and test them with pessimistic as well as optimistic assumptions.']]],
  ['Sales, Marketing & Customer Growth', 'Attract, convert and keep customers.', [
    ['Brand positioning and basic brand identity', 'Choose a name, voice, logo and look that express your positioning consistently across every place customers meet you.'],
    ['Digital marketing channels and content planning', 'Plan channels such as social media, search, email, WhatsApp and marketplaces, and a simple content calendar that matches where your customers actually spend time.'],
    ['Lead generation, sales funnel and conversion', 'A funnel moves people from awareness to interest, enquiry and purchase. Track leads at each stage to see where prospects drop off and improve that step.'],
    ['Customer service, retention and referrals', 'It is cheaper to keep a customer than to win a new one. Fast, honest service and good follow-up create repeat purchases and referrals.']]],
  ['Legal, Compliance & Business Setup', 'Awareness of structures, registrations and responsible practice. Always confirm current rules with a qualified professional.', [
    ['Overview of business structures and registration choices', 'Common choices include sole proprietorship, partnership, LLP and private limited company. Each differs in cost, liability, compliance and ability to raise funds.'],
    ['Introduction to GST, taxation and record keeping', 'Understand when GST registration may apply, how invoices work and why accurate books and records matter for taxes, loans and investors.'],
    ['Licences and sector-specific compliance awareness', 'Some businesses (food, finance, education, health and others) need special licences or approvals. Check the requirements for your sector before launch.'],
    ['Contracts, data privacy and responsible business practices', 'Put key agreements in writing, collect only the customer data you need, protect it, and treat customers, staff and suppliers fairly.']]],
  ['Funding & Investor Readiness', 'Understand funding options and prepare to ask for money.', [
    ['Bootstrapping and managing early cash needs', 'Bootstrapping means funding the business from savings and early revenue. It forces discipline: keep costs low, collect cash early and delay big spending until it is proven.'],
    ['Overview of bank finance, grants and startup schemes', 'Options include bank and MSME loans, government grants and startup schemes. Each has eligibility rules, paperwork and repayment or reporting duties, so check the current terms.'],
    ['Angel investors and venture capital basics', 'Angels invest personal money in early businesses; venture capital funds invest larger amounts in fast-growing ones. Investors expect a big opportunity, a strong team and a clear way to earn a return.'],
    ['Pitch deck, funding ask and use-of-funds planning', 'State how much you need, what you will spend it on and what milestones it will reach. A clear use-of-funds plan builds investor confidence.']]],
  ['Operations, People & Leadership', 'Run the business day to day and lead a team.', [
    ['Daily operations and process mapping', 'Map each step from customer order to delivery, find bottlenecks and write simple processes so quality does not depend on one person.'],
    ['Roles, hiring basics and team responsibilities', 'Define who does what, hire for skills and attitude, and agree clear responsibilities and expectations in writing.'],
    ['Leadership, communication and decision-making', 'Leaders set direction, communicate clearly, listen, and make timely decisions with the information available, then review and learn.'],
    ['Risk management and problem solving', 'List the main risks (cash, supply, people, legal, reputation), decide how to reduce each, and use a simple structured process to solve problems when they happen.']]],
  ['Digital Business, AI & Automation', 'Use digital tools and AI responsibly to work faster.', [
    ['E-commerce and online business fundamentals', 'Selling online needs a catalogue, payments, delivery, returns and customer support. Marketplaces and your own store each have different costs and control.'],
    ['Using digital tools for productivity and collaboration', 'Use shared documents, task boards, messaging, spreadsheets and cloud storage so the team stays organised and work is easy to hand over.'],
    ['Introduction to AI-assisted research and workflows', 'AI can summarise research, draft content and suggest ideas. Treat its output as a first draft: verify facts and keep a human in charge of decisions.'],
    ['Automation opportunities and responsible use of AI', 'Automate repetitive tasks such as reminders, reports and lead capture. Do not share confidential or personal data with unapproved AI tools, and be transparent when AI is used.']]],
  ['Pitching, Launch & Growth', 'Present the business, launch and plan growth.', [
    ['Preparing and delivering a business pitch', 'A pitch tells a short, clear story: problem, solution, market, business model, validation, competition, team, financial outlook and the ask. Practise until you can deliver it confidently.'],
    ['Negotiation and stakeholder communication', 'Prepare what you want, what you can give and your walk-away point. Listen, stay professional and keep investors, partners and customers informed.'],
    ['Launch readiness checklist and first-customer plan', 'Before launch confirm product, pricing, legal basics, payment, support and a specific plan to win the first customers and collect their feedback.'],
    ['Growth metrics, scaling options and next steps', 'Track a few metrics such as customers, revenue, cost to acquire a customer and retention. Scale only what works, and plan the next 90 days with measurable goals.']]]
];

const entModules = EM.map((m, i) => {
  const n = String(i + 1).padStart(2, '0');
  const docs = [['Module ' + n + ' Notes and Activities', 'PDF']];
  if (i === 0) docs.unshift(['Entrepreneurship Development Programme Booklet', 'PDF'], ['Programme at a Glance: 12 Key Skill Areas and 12-Week Roadmap', 'PDF']);
  if (i === 3) docs.push(['Business Model Canvas Template', 'DOC']);
  if (i === 5) docs.push(['Budget, Pricing and Break-even Spreadsheet', 'ZIP']);
  if (i === 8) docs.push(['Pitch Deck Outline', 'PPT']);
  if (i === EM.length - 1) docs.push(['Launch Readiness Checklist and 90-Day Roadmap Template', 'DOC']);
  return [m[0], m[2].map((l, k) => [l[0], l[1], 10 + ((k * 3 + i) % 6)]), docs];
});

const entQuiz = [
  [0, 'Entrepreneurship is best described as…', ['Copying an existing business', 'Identifying a real problem, building a useful solution and a sustainable business around it', 'Only raising money from investors', 'Working a job with a fixed salary'], 1],
  [0, 'What is a calculated risk?', ['Taking a risk without thinking', 'Testing small and deciding with evidence before investing heavily', 'Avoiding all risk', 'Borrowing the maximum possible'], 1],
  [1, 'What should you do before investing heavily in an idea?', ['Build the full product', 'Speak to potential customers and test a small version', 'Hire a large team', 'Print brochures'], 1],
  [1, 'What is an MVP?', ['The best-selling product', 'A small version of your solution that real users can try', 'A marketing video', 'A legal document'], 1],
  [2, 'Primary market research means…', ['Reading a published report', 'Collecting data yourself through interviews, surveys or observation', 'Copying competitors', 'Estimating without data'], 1],
  [2, 'Why map competitors?', ['To copy them exactly', 'To find how your business is clearly different and better for a specific customer', 'To avoid customers', 'To lower prices to zero'], 1],
  [3, 'Which is part of the Business Model Canvas?', ['Value proposition and revenue streams', 'Only the logo', 'Only the office address', 'Only the legal name'], 0],
  [3, 'A D2C business…', ['Sells only to other businesses', 'Sells directly to consumers without middlemen', 'Is a government department', 'Only earns subscriptions'], 1],
  [4, 'What does the executive summary of a business plan do?', ['Lists all employees', 'Gives the whole business story in one page', 'Replaces the financial plan', 'Is optional filler'], 1],
  [5, 'Break-even units are calculated as…', ['Fixed costs ÷ contribution per unit', 'Price × units', 'Revenue − tax', 'Profit ÷ price'], 0],
  [5, 'Contribution margin per unit is…', ['Price minus variable cost per unit', 'Price plus fixed cost', 'Only the profit after tax', 'The marketing budget'], 0],
  [5, 'Why can a profitable business still fail?', ['It cannot', 'It can run out of cash because cash flow differs from profit', 'Profit is illegal', 'Customers always pay late'], 1],
  [6, 'A sales funnel helps you…', ['Hide customers', 'See where prospects drop off between awareness and purchase', 'Remove prices', 'Avoid marketing'], 1],
  [7, 'Before launch in a regulated sector you should…', ['Ignore licences', 'Check licence and compliance requirements for that sector', 'Wait for a notice', 'Copy a competitor’s papers'], 1],
  [8, 'What does bootstrapping mean?', ['Funding the business from savings and early revenue', 'Only taking venture capital', 'Not having customers', 'Borrowing from unknown lenders'], 0],
  [8, 'What should a funding ask include?', ['Only the amount', 'The amount, what it will be spent on and the milestones it reaches', 'Only the team photo', 'Nothing'], 1],
  [9, 'Why map business processes?', ['To create paperwork', 'To find bottlenecks and keep quality from depending on one person', 'To avoid hiring', 'To reduce customers'], 1],
  [10, 'How should AI output be treated?', ['As always correct', 'As a first draft: verify facts and keep a human in charge', 'As legal advice', 'As confidential data to share everywhere'], 1],
  [11, 'Which items belong in a business pitch?', ['Only the logo', 'Problem, solution, market, model, validation, competition, team, financials and ask', 'Only jokes', 'Only the founder’s biography'], 1],
  [11, 'What is a first-customer plan?', ['A plan to avoid selling', 'A specific plan to win and learn from the first customers', 'A hiring policy', 'A tax return'], 1]
];

const ENT = {
  name: 'Entrepreneurship', icon: '🚀', cat: 'Entrepreneurship', partner: 'finsang',
  short: 'From a business idea to a launch-ready plan: validate a problem, research the market, design a business model, plan finances, win customers, understand funding and pitch with confidence.',
  overview: 'The Entrepreneurship Development Programme is a practical 3-month hybrid track for students, fresh graduates, aspiring and first-time founders, working professionals exploring a business idea and small-business owners. Across 12 modules you learn to identify a customer problem, test an idea, research the market, design a business model, write a business plan and go-to-market strategy, estimate costs, pricing and break-even, plan sales and marketing, understand legal and compliance basics, prepare for funding, run operations and teams, use digital tools and AI responsibly, and deliver a pitch with a 90-day launch roadmap. You build six practical projects that form a personal entrepreneurship portfolio. Outcomes depend on your participation, research quality and execution.',
  skills: ['Idea validation', 'Market research & analysis', 'Business model design', 'Strategic business planning', 'Financial planning & management', 'Pricing & unit economics', 'Sales & customer acquisition', 'Digital marketing & branding', 'Leadership & team management', 'Startup funding & fundraising', 'Business operations & growth', 'Pitching & negotiation'],
  careers: ['Startup Founder / Co-founder', 'Business Operations Associate', 'Business Development Executive', 'Startup Analyst Intern', 'Marketing & Growth Associate', 'Sales / Customer Success Associate', 'Small Business / Family Business Manager'],
  topics: EM.map((m) => m[0]),
  outcomes: ['Identify a real customer problem and test whether customers want the solution', 'Research customers, competitors and market opportunity', 'Design a business model with the Business Model Canvas', 'Write a business plan with a go-to-market strategy', 'Estimate startup costs, pricing, cash flow and break-even', 'Plan lead generation, a sales funnel and customer retention', 'Understand funding options and prepare an investor-ready pitch', 'Create a 90-day launch roadmap with milestones, owners and risks'],
  roadmap: [['Weeks 1–2: Entrepreneurship fundamentals, problem discovery and idea validation. Output: problem statement + customer interview plan', 'Weeks 3–4: Market research, competitor analysis and business model design. Output: market research summary + Business Model Canvas', 'Suggested format: instructor-led sessions, case studies and peer feedback'], ['Weeks 5–6: Business planning, go-to-market strategy and operations. Output: business plan outline + launch strategy', 'Weeks 7–8: Financial planning, pricing, unit economics and compliance awareness. Output: budget + pricing and break-even sheet', 'Guided assignments with mentor or industry interaction where available'], ['Weeks 9–10: Sales, marketing, customer acquisition, leadership and funding. Output: customer growth plan + funding overview', 'Weeks 11–12: Pitching, final project review and launch roadmap. Output: pitch deck + 90-day action plan', 'Final presentation and project review']],
  assignments: [['Startup Idea Validation Report', 'Describe the problem, target customer, interview insights, competitor alternatives and your validation results.', -19, 15], ['Business Model Canvas', 'Map customer segments, value proposition, channels, customer relationships, revenue streams, key resources, activities, partners and costs.', -9, 15], ['Financial Plan & Pricing Sheet', 'Prepare estimated setup costs, monthly expenses, pricing logic, sales assumptions, a cash-flow estimate and the break-even calculation.', 4, 20], ['Marketing & Customer Acquisition Plan', 'Define positioning, marketing channels, lead-generation activities, the sales funnel and your customer-retention approach.', 12, 15], ['Investor / Stakeholder Pitch Deck', 'Present the problem, solution, market, business model, traction or validation, competition, team, financial outlook and ask.', 18, 15], ['Final Business Launch Roadmap', 'Create a 90-day action plan with milestones, owners, resources, risks and measurable outcomes.', 24, 20]],
  live: 'Learners build a venture portfolio through the track: a one-page business concept note, customer discovery summary, Business Model Canvas, basic financial model, marketing and sales plan, then a pitch deck and 90-day launch roadmap presented to mentors.',
  assess: ['Participation & class activities (10%)', 'Market research and idea validation (20%)', 'Business model and business plan (20%)', 'Financial and customer growth assignments (20%)', 'Final capstone project and pitch (30%)'],
  eligibility: ['Students and fresh graduates interested in business', 'Aspiring entrepreneurs and first-time founders', 'Working professionals exploring a business idea', 'Small-business owners who want to strengthen their fundamentals'],
  links: [['Startup India', 'https://www.startupindia.gov.in/'], ['GST Portal', 'https://www.gst.gov.in/'], ['Udyam Registration (MSME)', 'https://udyamregistration.gov.in/'], ['Ministry of Corporate Affairs', 'https://www.mca.gov.in/'], ['SIDBI', 'https://www.sidbi.in/']],
  modules: entModules,
  quiz: entQuiz,
  faqs: [['Do I need a business idea to join?', 'No. The first modules show you how to find and test a problem, so you can join with an idea or with none yet.'], ['What will I have at the end?', 'A portfolio of six projects: validation report, Business Model Canvas, financial plan and pricing sheet, marketing and acquisition plan, pitch deck and a 90-day launch roadmap.'], ['Does the programme guarantee funding or a business?', 'No. Funding, internships and startup success depend on your effort, the market and available opportunities. The programme teaches you the skills and prepares your plan.'], ['Is this legal or tax advice?', 'No. Legal, GST and compliance modules give awareness only. Always confirm current rules with a qualified professional.']]
};

module.exports = { entrepreneurship: ENT };
