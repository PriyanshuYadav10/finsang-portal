#!/usr/bin/env python3
"""Builds two Finsang Pro training books in the style of the Finance & Banking Premium Edition:
   - Finsang-Pro-Software-Development.(html|pdf)   Website · App · AI
   - Finsang-Pro-UI-UX-Design.(html|pdf)
AI is highlighted in every module (AI spotlight box) and through dedicated AI modules.
Usage: python3 build_trainingbooks.py   (needs Google Chrome + internet for web fonts)"""
import html, os, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
CHROME = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
ORG = 'Finsang India Digital Solution Pvt. Ltd.'
E = html.escape


def M(t, sub, icon, concepts, recap, aispot, tools, steps, case, flags, practice, qs, ai=False):
    return dict(t=t, sub=sub, icon=icon, concepts=concepts, recap=recap, aispot=aispot, tools=tools,
                steps=steps, case=case, flags=flags, practice=practice, qs=qs, ai=ai)

# =============================== SOFTWARE DEVELOPMENT ===============================
SD = [
M('Software Development Fundamentals', 'Understand what software is, how it is built and the roles in a modern product team.', '💻',
  ['Software is a set of instructions that tells a computer what to do. Websites, mobile apps and AI tools are all software.',
   'The software development life cycle (SDLC) moves through requirements, design, build, test, deploy and maintain, usually in short Agile sprints.',
   'Product teams combine developers, designers, testers and product managers, and increasingly AI engineers.',
   'Good software solves a real user problem reliably, securely and at a reasonable cost.'],
  'Software matlab instructions jo computer ko batate hain kya karna hai. Website, app aur AI tools sab software hain. Pehle problem samjho, phir design, build, test aur deploy karo.',
  ('How AI is changing software work', ['AI coding assistants can draft code, tests and documentation in seconds.',
   'Developers now spend more time designing, reviewing and verifying than typing.',
   'Learn the fundamentals first, so you can judge whether AI output is right.']),
  ['VS Code', 'Chrome DevTools', 'GitHub', 'Claude / ChatGPT', 'Notion'],
  ['Understand the problem: who is the user, what do they need and how will success be measured?',
   'Break the problem into small features and write them as user stories.',
   'Build one small piece, test it, get feedback, then improve. Repeat in short cycles.',
   'Document decisions so teammates (and future you) understand why the code works the way it does.'],
  'A local clinic wants online appointment booking. A good trainee first asks who books (patients or reception), on which device, and what happens on cancellation, before choosing any technology.',
  ['Do not start coding before the problem and the users are clear.', 'Do not copy AI-generated code you cannot explain.', 'Do not skip testing because "it works on my laptop".'],
  'In pairs, pick an everyday app (for example a food-delivery app). List five features, the user each one serves, and one thing that could go wrong.',
  ['Name the six stages of the SDLC.', 'What is a user story? Write one example.', 'Why must a developer still understand code that AI writes?']),
M('How the Web Works', 'Learn what happens between typing a URL and seeing a page: clients, servers, DNS, HTTP and hosting.', '🌐',
  ['A browser (the client) sends an HTTP request; a server returns a response with HTML, CSS, JavaScript, images or data.',
   'DNS translates a domain name like example.com into the IP address of a server.',
   'HTTPS encrypts traffic using TLS. Every modern website should use it.',
   'The frontend runs in the user\'s browser; the backend runs on a server and talks to databases and other services.'],
  'Browser request bhejta hai, server response deta hai. DNS domain ko IP address mein badalta hai. Frontend browser mein chalta hai, backend server par.',
  ('AI on the web', ['AI features usually live on the backend: the browser calls your server, your server calls the AI API.',
   'Never put an AI API key in frontend code; anyone can read it in the browser.',
   'Ask an AI assistant to explain an unfamiliar HTTP error, then confirm it in the official docs.']),
  ['Chrome DevTools (Network tab)', 'curl', 'Postman'],
  ['Open DevTools, go to the Network tab and load any website.', 'Find the main HTML request; note its status code, size and time.',
   'Identify the requests for CSS, JavaScript, images and APIs.', 'Explain the request–response cycle aloud in simple words.'],
  'A student\'s website shows "Not secure" in the browser. The trainee checks that an SSL/TLS certificate is installed and that every page and image loads over HTTPS.',
  ['Do not confuse the domain name with hosting; they are separate services.', 'Never send passwords over plain HTTP.', 'Do not ignore 4xx and 5xx status codes in the Network tab.'],
  'Draw the journey of a request from typing a URL to a rendered page. Label DNS, server, response and browser rendering.',
  ['What does DNS do?', 'What is the difference between a 404 and a 500 status code?', 'Why should an AI API key never be in frontend code?']),
M('HTML5, CSS3 & Responsive Design', 'Build the structure and style of web pages that look good on every screen.', '🎨',
  ['HTML gives a page its structure using semantic elements such as header, nav, main, section and footer.',
   'CSS controls appearance: colours, fonts, spacing and layout with Flexbox and Grid.',
   'Responsive design uses fluid layouts and media queries so one page works on mobile, tablet and desktop.',
   'Accessible markup (alt text, form labels, headings in order) helps every user, including screen-reader users.'],
  'HTML page ka dhancha banata hai, CSS usko sundar banata hai. Flexbox aur Grid se layout banta hai, aur media queries se page mobile par bhi sahi dikhta hai.',
  ('Use AI as a layout partner', ['Describe a layout in words and ask AI for a semantic HTML and CSS starting point.',
   'Ask AI to review your markup for accessibility issues such as missing labels or alt text.',
   'Always test the result yourself at 375 px, 768 px and 1280 px widths.']),
  ['VS Code', 'Live Server', 'DevTools device mode', 'Tailwind CSS'],
  ['Sketch the page sections on paper first.', 'Write semantic HTML with no styling.',
   'Add a mobile-first CSS layout, then enhance it for larger screens with media queries.', 'Check spacing, contrast and keyboard navigation before calling it done.'],
  'A portfolio page looks perfect on a laptop but overflows on a phone. The trainee removes fixed pixel widths, switches the card row to a wrapping Grid and adds the viewport meta tag.',
  ['Do not use div for everything; semantic tags matter.', 'Do not forget the viewport meta tag.', 'Do not use images of text; use real text for accessibility and SEO.'],
  'Build a one-page profile with a header, about section, skills grid and contact section. Test it on your own phone.',
  ['Name four semantic HTML elements.', 'What is the difference between Flexbox and Grid?', 'What does "mobile-first" mean?']),
M('JavaScript Essentials', 'Add logic and interactivity: variables, functions, the DOM, events and asynchronous code.', '⚡',
  ['JavaScript runs in the browser (and on servers through Node.js) and makes pages interactive.',
   'Core building blocks: variables (let, const), data types, arrays, objects, conditions, loops and functions.',
   'The DOM lets JavaScript read and change the page; events react to clicks, typing and form submits.',
   'Asynchronous code (Promises, async/await, fetch) loads data from APIs without freezing the page.'],
  'JavaScript page ko interactive banata hai. DOM se page badalta hai, events se clicks handle hote hain, aur fetch/async-await se API ka data aata hai.',
  ('Learn faster with AI, without skipping the thinking', ['Ask AI to explain an error message line by line, not only to give the fix.',
   'Ask for small practice problems and check your own solution before asking for one.',
   'Paste only your own code; never paste company secrets or keys.']),
  ['Browser console', 'VS Code', 'Node.js', 'MDN Web Docs'],
  ['Write the logic in plain words (pseudocode) first.', 'Build one function at a time and check results with console.log.',
   'Connect the function to a DOM event such as a button click.', 'Handle errors: empty input, failed network calls and unexpected data.'],
  'A to-do app loses its tasks on refresh. The trainee saves the task list to localStorage on every change and loads it when the page starts.',
  ['Do not use var; prefer const and let.', 'Do not ignore failed fetch calls; check response.ok.', 'Do not trust user input without validating it.'],
  'Build an EMI calculator: inputs for amount, annual rate and months; show the EMI and total repayment. Use the EMI formula from the Finance & Banking book.',
  ['What is the difference between let and const?', 'What does async/await help with?', 'How do you react to a button click in JavaScript?']),
M('Modern Frontend with React', 'Build fast, reusable user interfaces with components, state and routing.', '⚛️',
  ['React builds interfaces from components: small reusable pieces such as Button, Card or Navbar.',
   'Props pass data into a component; state stores data that changes, and React re-renders when it does.',
   'Hooks such as useState and useEffect manage state and side effects like loading data.',
   'Frameworks such as Next.js add routing, server rendering and performance features on top of React.'],
  'React mein UI chhote components se banta hai. Props se data andar aata hai, aur state badalne par screen apne aap update hoti hai.',
  ('AI inside the interface', ['Build a chat component that streams an AI reply word by word.',
   'Show loading, error and "AI can make mistakes" states clearly.',
   'Use AI to generate component variations, then refactor them into your own design system.']),
  ['React', 'Vite', 'Next.js', 'Tailwind CSS', 'React DevTools'],
  ['Break the screen into a component tree.', 'Decide which component owns each piece of state.',
   'Build static components first, then add state and events.', 'Load data and handle the loading, empty and error states.'],
  'A product list calls the API on every keystroke in the search box. The trainee filters the already-loaded list in memory and debounces the API call.',
  ['Do not store the same data in several states.', 'Do not forget the key prop when rendering lists.', 'Do not put secret keys in React code; it ships to the browser.'],
  'Create a "Course Cards" page: one reusable Card component rendered from an array, with a search filter.',
  ['What is a component?', 'What is the difference between props and state?', 'Why must loading and error states be shown?']),
M('Backend Development & APIs', 'Create servers and REST APIs with Node.js and Express, including authentication.', '🖥️',
  ['The backend handles business logic, data storage, authentication and calls to other services.',
   'A REST API exposes resources through URLs and HTTP methods: GET, POST, PUT/PATCH and DELETE.',
   'Authentication checks who the user is (login, sessions, JWT); authorisation decides what they may do.',
   'Input validation, error handling and logging keep an API safe and easy to debug.'],
  'Backend server par chalta hai aur data, login aur business logic sambhalta hai. REST API URL aur GET/POST jaise methods se kaam karti hai.',
  ('Your backend is where AI lives', ['Create an endpoint such as POST /api/ask that sends a question to an AI model and returns the answer.',
   'Keep the AI key in an environment variable on the server.',
   'Add rate limits so one user cannot run up a huge AI bill.']),
  ['Node.js', 'Express', 'Postman', 'dotenv', 'JWT'],
  ['List the resources (users, courses, orders) and their endpoints.', 'Build one endpoint, test it in Postman, then move to the next.',
   'Validate every input and return clear status codes and messages.', 'Protect private routes with authentication and role checks.'],
  'Any logged-in student can open /api/admin/reports. The trainee adds an authorisation check so only admins can access it, and returns 403 to everyone else.',
  ['Never store plain-text passwords; hash them (for example with bcrypt).', 'Never commit .env files or keys to Git.', 'Do not show raw database errors to users.'],
  'Build a small Library API: list books, add a book and mark a book as borrowed. Test each route in Postman.',
  ['Name four HTTP methods and what each is used for.', 'What is the difference between authentication and authorisation?', 'Where should an AI API key be stored?']),
M('Databases: SQL & NoSQL', 'Store, query and model data with relational and document databases.', '🗄️',
  ['Relational databases (MySQL, PostgreSQL) store data in tables with rows, columns and relationships.',
   'Core SQL commands are SELECT, INSERT, UPDATE and DELETE, plus JOIN to combine tables.',
   'NoSQL databases such as MongoDB store flexible, JSON-like documents.',
   'Good data modelling, indexes and regular backups keep data correct, fast and safe.'],
  'Database mein data tables (SQL) ya documents (NoSQL) mein rehta hai. SELECT se data padhte hain, JOIN se tables jodte hain, aur backup hamesha zaroori hai.',
  ('Databases for AI', ['Vector databases store embeddings so AI can search by meaning, not only by keywords.',
   'AI can draft SQL from plain English; always run it on test data first.',
   'Never feed personal data to AI tools without permission and masking.']),
  ['MySQL / PostgreSQL', 'MongoDB', 'pgvector', 'DBeaver'],
  ['Identify the entities and relationships (students, courses, enrollments).', 'Design tables with primary and foreign keys.',
   'Write queries and add indexes for frequent searches.', 'Set up regular backups and restrict who can access the database.'],
  'A report query takes 20 seconds. The trainee reads the query plan, adds an index on the filtered column, and the query drops to under a second.',
  ['Never build SQL by joining strings with user input; use parameterised queries.', 'Do not run AI-generated UPDATE or DELETE statements on live data.', 'Do not skip backups.'],
  'Design tables for a course portal (students, courses, enrollments) and write a query that lists each student with their courses.',
  ['What is a primary key?', 'What is SQL injection and how do you prevent it?', 'What is a vector database used for?']),
M('Git, GitHub & Teamwork', 'Track changes, collaborate safely and review code like a professional team.', '🔀',
  ['Git records snapshots (commits) of your code so you can see history and undo mistakes.',
   'Branches let you build a feature without breaking the main code.',
   'Pull requests on GitHub let teammates review code before it is merged.',
   'Clear commit messages, small changes and code reviews keep a team fast and safe.'],
  'Git code ki history rakhta hai. Har feature alag branch mein banao, pull request se review karwao, phir main mein merge karo.',
  ('AI in the team workflow', ['AI can summarise a pull request and suggest review comments.',
   'AI review is a first pass; a human reviewer still approves the merge.',
   'Use AI to draft commit messages from your changes, then edit them.']),
  ['Git', 'GitHub', 'GitHub Desktop', 'GitHub Copilot'],
  ['Create a branch for each feature or fix.', 'Commit small, logical changes with clear messages.',
   'Open a pull request that explains what changed and why, and request a review.', 'Address the feedback, keep the branch updated, then merge.'],
  'Two trainees edit the same file and get a merge conflict. They read both versions, keep the correct lines, test the app and commit the resolution together.',
  ['Never commit passwords, keys or .env files.', 'Do not push directly to main on a team project.', 'Do not merge without running the app and its tests.'],
  'In pairs, each create a branch, change the same README section, resolve the conflict and merge through a pull request.',
  ['What is a commit?', 'Why use branches?', 'What should a good pull request description include?']),
M('Mobile App Development', 'Build Android and iOS apps from one codebase with Flutter or React Native.', '📱',
  ['Native apps are built separately for Android (Kotlin) and iOS (Swift); cross-platform tools build both from one codebase.',
   'Flutter uses the Dart language and widgets; React Native uses JavaScript and React components.',
   'Apps need navigation, state management, local storage and layouts for many screen sizes.',
   'Mobile users expect speed, tolerance of poor networks and careful use of battery and data.'],
  'Flutter ya React Native se ek hi code se Android aur iOS dono app bante hain. Navigation, state aur offline handling mobile app ki zaroori cheezein hain.',
  ('AI features in your app', ['Camera plus AI: scan a document or recognise a product from a photo.',
   'Voice input and spoken AI replies for hands-free use.',
   'On-device models keep some data private and can work offline.']),
  ['Flutter', 'Dart', 'React Native', 'Expo', 'Android Studio'],
  ['Map the screens and the navigation flow.', 'Build reusable widgets or components for repeated UI.',
   'Connect screens to state and local storage.', 'Test on a real device, on small and large screens, and on a slow network.'],
  'An app crashes when the network drops. The trainee adds connectivity checks, cached data and a friendly "You are offline" message.',
  ['Do not ask for camera or location permission before it is needed.', 'Do not test only on an emulator.', 'Do not store login tokens in plain text on the device.'],
  'Build a three-screen Expense Tracker: expense list, add expense and monthly summary.',
  ['What is the difference between native and cross-platform apps?', 'Name two things mobile users expect.', 'Give one example of an AI feature in a mobile app.']),
M('App Backend, Firebase & Publishing', 'Connect apps to the cloud, add login and notifications, and publish to the app stores.', '🚀',
  ['Backend-as-a-Service tools such as Firebase provide authentication, databases, file storage and push notifications.',
   'Apps can also call your own REST API for custom business logic.',
   'Push notifications and analytics keep users engaged and show how the app is used.',
   'Publishing needs app icons, screenshots, a privacy policy, a signed build and store review.'],
  'Firebase se login, database aur notifications jaldi lag jaate hain. Play Store ya App Store par publish karne ke liye privacy policy, screenshots aur signed build chahiye.',
  ('Cloud AI for apps', ['Call AI through a cloud function so the key stays on the server.',
   'Use AI to draft store descriptions and release notes, then check them for accuracy.',
   'Disclose AI features and data use in your privacy policy.']),
  ['Firebase', 'Cloud Functions', 'Google Play Console', 'App Store Connect'],
  ['Set up sign-in (email, phone OTP or Google).', 'Write database rules so users can only see their own data.',
   'Add notifications and basic analytics events.', 'Prepare the store listing, privacy policy and a signed release build.'],
  'A test app lets any user read every other user\'s records. The trainee rewrites the database security rules so only the owner of a record can access it.',
  ['Never leave database rules open in production.', 'Do not collect data you do not need.', 'Do not publish without testing the release build.'],
  'Add login and a cloud-saved profile to your Expense Tracker app.',
  ['What does Firebase provide?', 'Why do database security rules matter?', 'Name three things needed to publish an app.']),
M('AI Fundamentals & Python', 'Understand what AI is and learn the Python skills every AI developer needs.', '🧠',
  ['Artificial Intelligence is software that does tasks needing human-like intelligence: understanding language, recognising images and making predictions.',
   'Machine Learning learns patterns from data; Generative AI creates new text, images, code or audio.',
   'Python is the main language for AI, with libraries such as NumPy, Pandas and scikit-learn.',
   'Data quality decides AI quality: biased or messy data produces biased or wrong results.'],
  'AI wo software hai jo data se seekhkar prediction ya naya content bana sakta hai. AI ke liye Python sabse zyada use hoti hai, aur achha data hi achha AI banata hai.',
  ('Hands-on AI lab', ['Clean a real dataset with Pandas: missing values, duplicates and wrong data types.',
   'Ask AI to explain each Pandas step, then rewrite it yourself.',
   'Write down where the data came from and what bias it may carry.']),
  ['Python', 'Jupyter / Google Colab', 'NumPy', 'Pandas', 'Matplotlib'],
  ['Define the question the data should answer.', 'Load and explore the data: shape, columns and missing values.',
   'Clean and transform it into a usable table.', 'Plot the patterns and write three plain-English findings.'],
  'A dataset of loan applications has blank income values. Instead of filling every blank with zero, the trainee investigates why values are missing, chooses a sensible strategy and documents it.',
  ['Do not trust a dataset without checking its source and quality.', 'Do not treat AI output as fact; verify it.', 'Do not use personal data without consent.'],
  'In Google Colab, load a public CSV, find its three most interesting patterns and present one chart.',
  ['What is the difference between AI, Machine Learning and Generative AI?', 'Name three Python libraries for working with data.', 'Why does data quality matter for AI?'], ai=True),
M('Machine Learning Basics', 'Train, evaluate and improve simple predictive models.', '📈',
  ['Supervised learning learns from labelled examples: regression predicts numbers, classification predicts categories.',
   'Unsupervised learning finds groups or patterns without labels, for example customer segments.',
   'Data is split into training and test sets so the model is judged on data it has not seen.',
   'Metrics such as accuracy, precision, recall and error show how good, and how fair, a model is.'],
  'Machine learning mein model examples se seekhta hai. Train aur test data alag rakho, aur accuracy ke saath precision aur recall bhi dekho.',
  ('Model, not magic', ['Train a model to predict a simple outcome (for example course completion) with scikit-learn.',
   'Compare it with a simple baseline; a model must beat a simple guess.',
   'Check whether errors are higher for any group of users.']),
  ['scikit-learn', 'Pandas', 'Jupyter', 'Kaggle datasets'],
  ['Frame the problem: what are you predicting, and why?', 'Prepare the features and split the data into training and test sets.',
   'Train a simple model first, then try improvements.', 'Evaluate on the test data and explain the limits honestly.'],
  'A model reports 95% accuracy, but 95% of the data belongs to one class. The trainee checks precision and recall, finds the model ignores the smaller class, and rebalances the data.',
  ['Do not test on the training data.', 'Do not report accuracy alone on imbalanced data.', 'Do not use a model for decisions about people without human review.'],
  'Train a classifier on a public dataset and present a confusion matrix with two lines of explanation.',
  ['What is the difference between regression and classification?', 'Why split data into training and test sets?', 'When is accuracy misleading?'], ai=True),
M('Generative AI, LLMs & Prompt Engineering', 'Understand large language models and write prompts that give reliable results.', '✨',
  ['Large Language Models (LLMs) such as Claude, GPT and Gemini generate text from patterns learned during training on very large amounts of text.',
   'They work with tokens and a limited context window; longer input costs more and may be cut off.',
   'LLMs can "hallucinate": give confident but wrong answers, so outputs need checking.',
   'Prompt engineering means giving a clear role, context, task, examples and the exact output format you need.'],
  'LLM text ke patterns se jawab banata hai, lekin kabhi-kabhi galat jawab bhi confidently de deta hai. Clear context, examples aur output format doge to result behtar aayega.',
  ('A prompt pattern to remember', ['Role: "You are a helpful banking-terms explainer."',
   'Context and task: give the facts and say exactly what to do with them.',
   'Format and check: ask for JSON or bullet points, then test with tricky inputs.']),
  ['Claude', 'ChatGPT', 'Gemini', 'API consoles / playgrounds'],
  ['Write a first prompt and test it on five different inputs.', 'Note the failures: wrong facts, wrong format, too long.',
   'Improve the prompt with clearer instructions and examples.', 'Save the final prompt with its test cases so others can reuse it.'],
  'A prompt that summarises loan terms sometimes invents an interest rate. The trainee tells the model to use only the text provided and to write "not stated" when a value is missing.',
  ['Do not paste confidential or personal data into public AI tools.', 'Do not accept AI facts without a source.', 'Do not judge a prompt from a single test.'],
  'Write a prompt that turns a product description into a five-bullet listing in JSON. Test it on five products.',
  ['What is a hallucination?', 'Name four parts of a good prompt.', 'Why should prompts be tested on many inputs?'], ai=True),
M('Building AI-Powered Apps', 'Call AI APIs from your own website or app and ship real AI features.', '🔌',
  ['AI providers (Anthropic, OpenAI, Google) offer APIs that your backend calls with a prompt to get a response.',
   'A system prompt sets the assistant\'s behaviour; user messages carry the request.',
   'Streaming shows the answer as it is generated, so the app feels fast.',
   'Structured output (JSON) lets your code use AI results reliably. Cost depends on the tokens used.'],
  'AI API ko apne backend se call karo aur key server par rakho. Streaming se jawab turant dikhne lagta hai, aur JSON output ko code aasani se use kar sakta hai.',
  ('Build it: AI study helper', ['Frontend: a chat box. Backend: POST /api/ask calls the AI model.',
   'A system prompt keeps answers on course topics and short.',
   'Log usage, add rate limits and show "AI can make mistakes".']),
  ['Anthropic / OpenAI / Gemini SDKs', 'Node.js or Python', 'Environment variables'],
  ['Pick a use case where AI clearly helps the user.', 'Build a backend endpoint that calls the AI API with a system prompt.',
   'Stream or return the result, and handle errors and timeouts.', 'Measure quality on test questions and track the cost per request.'],
  'An AI feature costs far more than expected. The trainee limits answer length, caches answers to repeated questions and uses a smaller model for simple tasks.',
  ['Never expose API keys in the frontend or in Git.', 'Do not let users send unlimited requests.', 'Do not ship without testing harmful and off-topic inputs.'],
  'Add an "Explain this term" AI button to your React Course Cards page.',
  ['Why call AI from the backend?', 'What does streaming improve?', 'Name two ways to control AI cost.'], ai=True),
M('RAG, AI Agents & Automation', 'Make AI answer from your own documents and complete multi-step tasks.', '🤖',
  ['Retrieval-Augmented Generation (RAG) finds the relevant parts of your documents and gives them to the model, so answers are grounded in your data.',
   'Embeddings turn text into numbers that capture meaning; a vector database searches them.',
   'AI agents use tools (search, database, email, calculators) and plan several steps to finish a task.',
   'Standards such as the Model Context Protocol (MCP) and tools such as n8n connect AI to real systems.'],
  'RAG mein AI pehle aapke documents se sahi hissa dhundta hai, phir jawab deta hai. Agents tools use karke multi-step kaam poora karte hain.',
  ('Build it: document chatbot', ['Split a policy PDF into chunks and create embeddings.',
   'Retrieve the best chunks for each question and cite them in the answer.',
   'If nothing relevant is found, the bot says so instead of guessing.']),
  ['pgvector / Chroma', 'Embeddings API', 'LangChain / LlamaIndex', 'n8n', 'MCP'],
  ['Collect and clean the source documents.', 'Chunk, embed and store them in a vector database.',
   'Retrieve the relevant chunks and send them with the question to the model.', 'Test answers against a set of known questions and fix weak spots.'],
  'A FAQ bot answers fee questions from an outdated document. The trainee adds dates to documents, removes old files and re-indexes the knowledge base.',
  ['Do not let an agent take irreversible actions (payments, deletions) without human approval.', 'Do not index documents users are not allowed to see.', 'Do not skip citations; users need to verify answers.'],
  'Build a RAG bot over this training book and test it with ten questions.',
  ['What problem does RAG solve?', 'What are embeddings?', 'Why should agents need approval for risky actions?'], ai=True),
M('AI-Assisted Coding & Responsible AI', 'Use AI coding assistants productively and build AI that is safe, fair and private.', '🛡️',
  ['AI coding assistants (GitHub Copilot, Claude Code, Cursor, ChatGPT) can write, explain, test and refactor code.',
   'The developer stays responsible: review every change, run the tests and understand what was added.',
   'Responsible AI means fairness, privacy, transparency, safety and human oversight.',
   'India\'s Digital Personal Data Protection (DPDP) Act and company policies govern how personal data may be used.'],
  'AI assistant code jaldi likhta hai, lekin zimmedari developer ki hai: review karo, tests chalao. Responsible AI matlab privacy, fairness aur human control.',
  ('The AI pair-programming loop', ['Plan: describe the task and its constraints clearly.',
   'Generate: let AI draft the code and tests.',
   'Verify: read, run the tests and check security, then commit.']),
  ['GitHub Copilot', 'Claude Code', 'Cursor', 'ESLint', 'Test runners'],
  ['Give the assistant context: the goal, the files involved and the rules to follow.', 'Ask for small changes rather than one huge rewrite.',
   'Review the change line by line and run the tests.', 'Check licences, secrets and security before merging.'],
  'AI-generated code passes a quick check but logs user passwords to the console. Code review catches it; the trainee removes the log and adds a test.',
  ['Do not merge AI code you have not read.', 'Do not share company code with AI tools your company has not approved.', 'Do not use AI to make decisions about people without human review.'],
  'Use an AI assistant to add one feature to your project, then write a short review of what changed and why.',
  ['Who is responsible for AI-written code?', 'Name four principles of responsible AI.', 'Why ask AI for small changes?'], ai=True),
M('Testing, Security & Deployment', 'Ship reliable, secure software and keep it running in production.', '🔒',
  ['Unit tests check small functions; integration and end-to-end tests check that the parts work together.',
   'Common security risks include injection, broken authentication, exposed secrets and cross-site scripting (see the OWASP Top 10).',
   'CI/CD pipelines run tests and deploy automatically on each change.',
   'Hosting platforms (Vercel, Render, cloud servers) run apps; monitoring and logs show problems early.'],
  'Testing se bugs pehle pakde jaate hain. OWASP risks dhyan mein rakho, secrets kabhi code mein mat daalo, aur CI/CD se deploy automatic karo.',
  ('AI for quality', ['Ask AI to suggest edge-case tests you might miss.',
   'Use AI to explain a security warning, then verify it with OWASP guidance.',
   'For AI features, keep a set of test prompts and check the answers before every release.']),
  ['Jest / Pytest', 'Playwright', 'GitHub Actions', 'Vercel / Render', 'OWASP ZAP'],
  ['Write tests for critical logic before release.', 'Scan for secrets and vulnerable dependencies.',
   'Automate build, test and deploy with CI/CD.', 'Watch logs and errors after release, and roll back if needed.'],
  'A release breaks login for every user. Because the team uses CI/CD with versioned releases, they roll back in minutes and add a test for the bug.',
  ['Do not deploy without a rollback plan.', 'Do not keep secrets in the repository.', 'Do not ignore dependency security alerts.'],
  'Add five unit tests and a GitHub Actions workflow to your project.',
  ['What is the difference between a unit test and an end-to-end test?', 'Name three OWASP risks.', 'What does CI/CD automate?']),
M('Capstone, Portfolio & Career Readiness', 'Bring everything together in a real project and prepare for developer interviews.', '🎓',
  ['A capstone is a complete, deployed project that solves a real problem, ideally with an AI feature.',
   'A strong portfolio shows live links, GitHub code, a short write-up and what you personally built.',
   'Interviews test fundamentals, problem solving, how you explain your projects, and communication.',
   'A good developer knows when to ask, document and escalate instead of guessing.'],
  'Capstone project ko live deploy karo, GitHub par clean code rakho aur samjhao ki aapne kya banaya. Interview mein basics aur clear communication sabse zaroori hain.',
  ('Capstone ideas with AI', ['AI loan-terms explainer website for customers.',
   'Document Q&A chatbot app using RAG.',
   'AI listing generator for online sellers.']),
  ['GitHub', 'Vercel / Render', 'Loom (demo video)', 'LinkedIn'],
  ['Choose a problem and write a one-page project plan.', 'Build in weekly milestones with demos.',
   'Deploy, write a README and record a two-minute demo.', 'Practise explaining your project, its trade-offs and how you used AI.'],
  'A trainee\'s project works but has no README, so a recruiter cannot run it. Adding setup steps, screenshots and a live link turns it into the strongest item on the resume.',
  ['Do not present team work as solo work.', 'Do not claim skills you cannot demonstrate.', 'Do not hide AI use; explain how you used it and checked it.'],
  'Present your capstone to the group in five minutes, then answer three questions.',
  ['What makes a strong portfolio project?', 'How would you explain AI use in your project?', 'What should you do when you do not know an answer?']),
]

SD_GLOSSARY = [
 ('AI agent', 'An AI system that uses tools and plans several steps to complete a task.'),
 ('API', 'Application Programming Interface; a defined way for programs to talk to each other.'),
 ('Backend', 'Server-side code that handles data, logic and security.'),
 ('CI/CD', 'Continuous Integration / Continuous Delivery; automated testing and deployment.'),
 ('Commit', 'A saved snapshot of code changes in Git.'),
 ('DNS', 'Domain Name System; translates domain names into server IP addresses.'),
 ('DOM', 'Document Object Model; the page structure JavaScript can read and change.'),
 ('Embedding', 'A list of numbers that represents the meaning of text, used for semantic search.'),
 ('Frontend', 'The part of an app users see and interact with in the browser or on the device.'),
 ('Hallucination', 'A confident but incorrect answer produced by an AI model.'),
 ('HTTPS', 'Encrypted version of HTTP, the protocol browsers and servers use.'),
 ('JSON', 'A simple text format for structured data used by most APIs.'),
 ('LLM', 'Large Language Model; an AI model that understands and generates text.'),
 ('OWASP Top 10', 'A widely used list of the most critical web security risks.'),
 ('Prompt', 'The instruction and context given to an AI model.'),
 ('RAG', 'Retrieval-Augmented Generation; AI answers grounded in retrieved documents.'),
 ('REST', 'A common style for web APIs using URLs and HTTP methods.'),
 ('SDLC', 'Software Development Life Cycle: plan, design, build, test, deploy, maintain.'),
 ('Token', 'A small piece of text an AI model reads or writes; used to measure cost and limits.'),
 ('Vector database', 'A database that stores embeddings and finds the most similar ones.'),
]
SD_MCQ = [
 ('Where should an AI API key be stored?', ['In frontend JavaScript', 'In a public GitHub repository', 'In a server-side environment variable', 'In the README file'], 'C'),
 ('What does DNS do?', ['Encrypts traffic', 'Translates domain names into IP addresses', 'Stores user files', 'Runs JavaScript'], 'B'),
 ('Which of these is a semantic HTML element?', ['div', 'span', 'nav', 'b'], 'C'),
 ('What is an AI "hallucination"?', ['A slow response', 'A confident but incorrect answer', 'A security patch', 'A design style'], 'B'),
 ('What does RAG add to an AI model?', ['Random answers', 'Retrieval of relevant content from your own documents', 'Better graphics', 'Faster typing'], 'B'),
 ('Who is responsible for AI-generated code that is merged?', ['The AI vendor', 'Nobody', 'The developer and team who review and merge it', 'The end user'], 'C'),
 ('How do you prevent SQL injection?', ['Longer passwords', 'Parameterised queries', 'More indexes', 'A bigger server'], 'B'),
 ('Why use Git branches?', ['To delete history', 'To build features safely without breaking the main code', 'To speed up the internet', 'To store passwords'], 'B'),
 ('When is accuracy alone a misleading metric?', ['Never', 'On imbalanced data', 'On any large dataset', 'Only for regression'], 'B'),
 ('What should an AI agent need before an irreversible action such as a payment?', ['Nothing', 'Human approval', 'More tokens', 'A faster model'], 'B'),
]
SD_REFS = [
 ('MDN Web Docs: HTML, CSS and JavaScript', 'https://developer.mozilla.org/'),
 ('web.dev: modern web guidance', 'https://web.dev/'),
 ('React documentation', 'https://react.dev/'),
 ('Node.js documentation', 'https://nodejs.org/en/docs'),
 ('Flutter documentation', 'https://docs.flutter.dev/'),
 ('Python documentation', 'https://docs.python.org/3/'),
 ('scikit-learn user guide', 'https://scikit-learn.org/stable/user_guide.html'),
 ('Anthropic (Claude) developer documentation', 'https://docs.anthropic.com/'),
 ('OpenAI platform documentation', 'https://platform.openai.com/docs'),
 ('Google AI for developers (Gemini)', 'https://ai.google.dev/'),
 ('OWASP Top 10', 'https://owasp.org/www-project-top-ten/'),
 ('Git documentation', 'https://git-scm.com/doc'),
]

# =============================== UI / UX ===============================
UX = [
M('Introduction to UI/UX Design', 'Understand what UI and UX mean, how they differ, and what designers do every day.', '🎯',
  ['UX (user experience) is how a product feels to use: is it useful, easy and pleasant?',
   'UI (user interface) is what users see and touch: screens, buttons, colours, text and icons.',
   'The design process: research, define, ideate, design, prototype, test and iterate.',
   'Designers work closely with product managers, developers, researchers and content writers.'],
  'UX matlab product use karne ka poora experience, UI matlab screen par jo dikhta hai. Design process research se shuru hota hai, sirf sundar screen se nahi.',
  ('AI in a designer\'s day', ['AI speeds up research summaries, copy drafts and layout exploration.',
   'Designers increasingly design AI features: chat, recommendations and smart forms.',
   'Taste, empathy and judgement remain human skills. AI assists; you decide.']),
  ['Figma', 'FigJam', 'Miro', 'Notion'],
  ['Identify the user and their goal.', 'Find the main problem in the current experience.',
   'Explore several solutions before choosing one.', 'Test with real users and improve.'],
  'A bank app looks modern, but users cannot find "Download statement". A UX review shows the option is hidden three levels deep; moving it to the account page fixes the problem.',
  ['Do not design only for yourself.', 'Do not confuse "pretty" with "usable".', 'Do not skip testing because of deadlines.'],
  'Pick an app you use daily. List three things that feel good and three that frustrate you, and explain why.',
  ['What is the difference between UI and UX?', 'Name the stages of the design process.', 'Who does a designer work with?']),
M('Design Principles & Visual Hierarchy', 'Use contrast, alignment, spacing and hierarchy so users see what matters first.', '👁️',
  ['Visual hierarchy guides the eye using size, weight, colour, position and spacing.',
   'Core principles: contrast, alignment, repetition, proximity, balance and white space.',
   'Gestalt principles explain how people group elements: proximity, similarity and closure.',
   'Consistency makes interfaces predictable and quicker to learn.'],
  'Hierarchy batata hai user pehle kya dekhe. Contrast, alignment, spacing aur consistency se design saaf aur samajhne mein aasaan banta hai.',
  ('Check your hierarchy with AI', ['Share a screenshot and ask AI what a first-time user notices first; compare it with your intent.',
   'Generate three layout variations of the same content to compare hierarchy.',
   'Treat AI feedback as a second opinion, not a final verdict.']),
  ['Figma', 'Squint test', 'Attention heat-map tools'],
  ['Decide the single most important action on the screen.', 'Make it the strongest element using size, colour or position.',
   'Group related items and add white space between groups.', 'Do the squint test: blur your eyes and check what stands out.'],
  'A sign-up page has five bright buttons, so users miss "Create account". Keeping one primary button and turning the rest into secondary links increases sign-ups.',
  ['Do not make everything bold or bright.', 'Do not mix many alignments on one screen.', 'Do not remove white space just to "fit more".'],
  'Redesign a cluttered poster or screen using only hierarchy changes: no new content allowed.',
  ['What is visual hierarchy?', 'Name four design principles.', 'What is the squint test?']),
M('Colour, Typography & Layout Grids', 'Choose readable type, accessible colours and consistent grids.', '🎨',
  ['Typography: choose one or two typefaces, a clear type scale and comfortable line length and spacing.',
   'Colour: a palette with primary, secondary, neutral and status colours (success, warning, error).',
   'Text contrast must meet accessibility guidelines: WCAG AA requires 4.5:1 for normal text.',
   'Grids (for example 8-point spacing and 12-column layouts) keep spacing and alignment consistent.'],
  'Ek ya do fonts, clear type scale aur accessible colour contrast rakho. 8-point grid se spacing consistent rehti hai.',
  ('AI for visual systems', ['Generate palette options from a brand mood, then test their contrast.',
   'Ask AI to propose a type scale and explain the ratios.',
   'Always verify contrast with a checker; AI can get it wrong.']),
  ['Figma', 'Contrast checkers', 'Google Fonts', 'Coolors'],
  ['Define the brand mood and the audience.', 'Pick a type pair and a type scale.',
   'Build a colour palette and check every text and background pair for contrast.', 'Set a spacing and grid system and apply it everywhere.'],
  'Light-grey text on white looks elegant but fails contrast, and older users struggle to read it. Darkening the text to 4.5:1 keeps the style and fixes readability.',
  ['Do not use colour alone to show meaning (for example only red and green).', 'Do not use more than two or three typefaces.', 'Do not ignore contrast ratios.'],
  'Create a mini style guide: type scale, colour palette with contrast scores, and spacing tokens.',
  ['What contrast ratio does WCAG AA require for body text?', 'Why use an 8-point grid?', 'Why should status not be shown by colour alone?']),
M('User Research Methods', 'Learn what users really need through interviews, surveys and observation.', '🔍',
  ['Research reduces guesswork: designers learn behaviour, needs, pain points and context.',
   'Qualitative methods (interviews, observation) explain why; quantitative methods (surveys, analytics) show how many.',
   'Good interview questions are open, neutral and about past behaviour, not imagined futures.',
   'Consent, privacy and respectful handling of participant data are essential.'],
  'Research se pata chalta hai user ko sach mein kya chahiye. Open aur neutral sawal pucho, aur participant ka consent aur privacy ka dhyan rakho.',
  ('AI-powered research', ['Use AI to draft an interview guide, then remove leading questions.',
   'Summarise transcripts and cluster themes with AI, then check them against the raw notes.',
   'Remove names and personal details before using any AI tool.']),
  ['Google Forms', 'Zoom / Meet', 'Dovetail', 'FigJam', 'AI summarisers'],
  ['Define the research goals and questions.', 'Recruit five to eight representative participants and take their consent.',
   'Run the interviews or tests and take notes.', 'Group the findings into themes and insights.'],
  'A team assumes students want more video lessons. Interviews reveal the real pain is not knowing what to study next, which leads to a progress dashboard instead.',
  ['Do not ask leading questions ("Wouldn\'t you love…?").', 'Do not record without consent.', 'Do not treat AI summaries as findings without checking the source.'],
  'Interview two classmates about how they manage money each month and list three insights.',
  ['What is the difference between qualitative and quantitative research?', 'Give one good question and one leading question.', 'Why remove personal data before using AI?']),
M('Personas, Journey Maps & Problem Statements', 'Turn research into personas, journeys and clear problems to solve.', '🗺️',
  ['Personas are research-based profiles of key user groups, with their goals and frustrations.',
   'A journey map shows each step a user takes, what they think and feel, and where problems occur.',
   'A problem statement or "How Might We" question frames the challenge without jumping to a solution.',
   'Every artefact must come from evidence, not stereotypes.'],
  'Persona user groups ko represent karta hai, journey map har step ka experience dikhata hai, aur "How Might We" sawal sahi problem par focus karata hai.',
  ('AI as a synthesis assistant', ['Draft a persona structure from your research notes with AI.',
   'Ask AI to spot missing steps in a journey map.',
   'Check for stereotypes; remove anything that is not in your data.']),
  ['FigJam', 'Miro', 'Notion'],
  ['Group research findings into patterns.', 'Create one to three personas from real data.',
   'Map the current journey and mark the pain points.', 'Write three to five "How Might We" questions.'],
  'A persona describes "Rahul, 25, loves tech" with no evidence. The team rebuilds it from interview quotes and finds the main user is a first-time smartphone user.',
  ['Do not invent personas without research.', 'Do not use stereotypes based on gender, age or region.', 'Do not write problem statements that already contain the solution.'],
  'Create a journey map for "applying for a loan online" and mark three pain points.',
  ['What is a persona?', 'What does a journey map show?', 'Write one "How Might We" question.']),
M('Information Architecture & User Flows', 'Organise content and design the paths users take to finish tasks.', '🧭',
  ['Information architecture (IA) is how content is organised, labelled and found.',
   'Sitemaps show the structure; user flows show the steps to complete a task.',
   'Card sorting helps match navigation to how users think.',
   'Fewer steps and clear labels reduce drop-off.'],
  'IA content ko organise karta hai, user flow task ke steps dikhata hai. Labels clear aur steps kam hon to user kaam poora karta hai.',
  ('AI for structure', ['Ask AI to propose a sitemap from a content list, then validate it with card sorting.',
   'Use AI to find unnecessary steps in a flow.',
   'Design flows for AI features too: what happens when the AI fails or is unsure?']),
  ['FigJam', 'Whimsical', 'Optimal Workshop'],
  ['List all content and features.', 'Group them using card sorting with real users.',
   'Draw the sitemap and the key user flows.', 'Remove unnecessary steps and test the labels.'],
  'Users search for "EMI" but the menu says "Repayment Instruments". Renaming the label to users\' own words cuts support calls.',
  ['Do not use internal jargon in navigation.', 'Do not hide key tasks deep in menus.', 'Do not forget error and empty paths in flows.'],
  'Design the user flow for booking a doctor\'s appointment, including the cancellation path.',
  ['What is information architecture?', 'What is card sorting?', 'Why include error paths in a flow?']),
M('Wireframing', 'Sketch and build low- and mid-fidelity layouts before visual design.', '📐',
  ['Wireframes show layout and content priority without colour or detail.',
   'Low-fidelity sketches are fast for exploring ideas; mid-fidelity wireframes add real structure.',
   'Wireframes keep the discussion on function, not looks.',
   'Use real content early; placeholder text hides layout problems.'],
  'Wireframe design ka blueprint hai: bina colour ke layout aur priority dikhata hai. Pehle jaldi sketch karo, phir detail badhao.',
  ('From text to wireframe', ['Text-to-UI tools can turn a prompt into a rough wireframe in seconds.',
   'Generate several directions, then pick the best and refine it by hand.',
   'Check AI layouts against your user flow; they often miss edge cases.']),
  ['Paper and pen', 'Figma', 'Balsamiq', 'AI wireframe tools'],
  ['Sketch three to five quick layout ideas on paper.', 'Pick the strongest and build a grey-box wireframe.',
   'Add real headings and content.', 'Review it with a teammate against the user flow.'],
  'A wireframe uses "Lorem ipsum" everywhere. When real Hindi and English content is added, labels overflow; catching this early saves rework.',
  ['Do not jump to colours before the structure is agreed.', 'Do not use only placeholder text.', 'Do not wireframe only the happy path.'],
  'Wireframe the three main screens of a student dashboard app.',
  ['What is a wireframe for?', 'What is the difference between low and mid fidelity?', 'Why use real content in wireframes?']),
M('Figma Essentials', 'Master the industry-standard design tool: frames, auto layout, components and variants.', '🖌️',
  ['Frames are screens or containers; layers and groups organise the design.',
   'Auto layout makes designs respond to content like real code (padding, gap, direction).',
   'Components and variants let you reuse elements and update them everywhere at once.',
   'Styles and variables store colours, text styles and spacing for consistency.'],
  'Figma mein frames, auto layout aur components sabse zaroori hain. Ek component update karo, har jagah update ho jaata hai.',
  ('Figma plus AI', ['Figma\'s AI features can rename layers, fill placeholder content and suggest layouts.',
   'Plugins can create images and icons from prompts.',
   'Keep files tidy; AI works better on well-named, well-structured layers.']),
  ['Figma', 'Figma AI', 'Figma community plugins'],
  ['Set up the page structure and frame sizes.', 'Build key elements with auto layout.',
   'Turn repeated elements into components with variants.', 'Apply colour and text styles everywhere.'],
  'A designer changes the button colour on 40 screens by hand and misses three. Turning the button into a component makes the next change take seconds.',
  ['Do not detach components without a reason.', 'Do not leave layers unnamed ("Frame 482").', 'Do not hard-code colours instead of using styles.'],
  'Build a button component with primary, secondary and disabled variants using auto layout.',
  ['What does auto layout do?', 'Why use components?', 'What are variants?']),
M('UI Components & Design Systems', 'Build consistent, scalable interfaces with tokens, components and guidelines.', '🧩',
  ['A design system is a shared library of tokens, components, patterns and usage guidelines.',
   'Design tokens store decisions such as colour, spacing and corner radius as named values.',
   'Common components: buttons, inputs, cards, modals, navigation, alerts and tables.',
   'Every component needs its states: default, hover, focus, disabled, loading and error.'],
  'Design system ek shared library hai: tokens, components aur rules. Har component ke saare states (hover, error, loading) design karna zaroori hai.',
  ('AI and design systems', ['Ask AI to list the missing states for a component.',
   'Generate first drafts of usage documentation, then edit them.',
   'Design AI-specific components: chat bubble, "thinking" indicator, source citation.']),
  ['Figma variables', 'Storybook', 'Material Design', 'Apple HIG'],
  ['Audit existing screens for repeated patterns.', 'Define tokens for colour, type, spacing and radius.',
   'Build components with all their states.', 'Document when and how to use each one.'],
  'Three teams build three different date pickers. One shared design-system component ends the inconsistency and speeds up development.',
  ['Do not forget focus and error states.', 'Do not create a new component when an existing one works.', 'Do not let the design system drift from the coded version.'],
  'Create tokens and an input-field component with default, focus, error and disabled states.',
  ['What is a design token?', 'Name five component states.', 'Why do design systems save time?']),
M('Interaction Design & Prototyping', 'Bring designs to life with interactions, motion and clickable prototypes.', '🔄',
  ['Interaction design defines how the interface responds to user actions.',
   'Feedback (loading, success, error) tells users what happened.',
   'Micro-interactions and subtle motion guide attention and show changes of state.',
   'Clickable prototypes let you test flows before any code is written.'],
  'Interaction design batata hai user action par interface kaise react kare. Prototype se bina code ke flow test ho jaata hai.',
  ('Prototype AI behaviour', ['Prototype how an AI reply appears: typing indicator, streaming text, sources.',
   'Design for uncertainty: "I\'m not sure, here is what I found".',
   'AI tools can turn a prompt into an interactive prototype; check it against your flow.']),
  ['Figma prototyping', 'Smart Animate', 'ProtoPie'],
  ['Define the key flow to prototype.', 'Link the screens and add transitions.',
   'Add feedback for every action.', 'Test the prototype with three to five users.'],
  'Users tap "Pay" twice because nothing happens for two seconds, which causes double payments. A loading state and a disabled button solve it.',
  ['Do not use motion that slows users down.', 'Do not leave any action without feedback.', 'Do not forget users who prefer reduced motion.'],
  'Prototype a four-screen checkout flow with loading and success states.',
  ['What is a micro-interaction?', 'Why is feedback important?', 'How would you show that the AI is "thinking"?']),
M('Accessibility & Inclusive Design', 'Design products everyone can use, including people with disabilities.', '♿',
  ['Accessibility means people with visual, hearing, motor or cognitive disabilities can use the product.',
   'The WCAG principles are Perceivable, Operable, Understandable and Robust (POUR).',
   'Key checks: contrast, text size, keyboard access, focus states, alt text, captions and touch-target size.',
   'Inclusive design also considers language, low literacy, older users and low-cost devices.'],
  'Accessibility matlab product sabke liye usable ho. Contrast, keyboard access, alt text aur bade touch targets ka dhyan rakho.',
  ('AI for accessibility', ['AI can draft alt text; review it for accuracy and context.',
   'Use AI to simplify complex text for low-literacy users.',
   'Well-designed voice and AI assistants open products to more people.']),
  ['WCAG 2.2', 'Contrast checkers', 'TalkBack / VoiceOver'],
  ['Check colour contrast and text sizes.', 'Make sure every action works with a keyboard and a screen reader.',
   'Add alt text, labels and captions.', 'Test with real assistive technology.'],
  'An icon-only menu confuses screen-reader users. Adding visible labels and accessible names makes it usable for everyone.',
  ['Do not rely on colour alone.', 'Do not remove focus outlines without a replacement.', 'Do not use tiny touch targets; aim for at least 44 × 44 px.'],
  'Audit one screen of a popular app against eight accessibility checks.',
  ['What does POUR stand for?', 'Name four accessibility checks.', 'Why must AI-generated alt text be reviewed?']),
M('Usability Testing & Iteration', 'Test designs with real users and improve them based on evidence.', '🧪',
  ['Usability testing means watching real users attempt real tasks to find problems.',
   'Around five users typically reveal most of the major problems in one round.',
   'Moderated tests allow follow-up questions; unmoderated tests scale faster.',
   'Findings are ranked by severity and frequency, then fixed and tested again.'],
  'Usability testing mein real users ko task do aur dekho kahan atakte hain. Problems ko severity ke hisaab se fix karo aur dobara test karo.',
  ('AI in testing', ['Draft task scenarios with AI, then make them realistic.',
   'Transcribe and tag session recordings with AI to save time.',
   'Never let AI replace watching real users struggle.']),
  ['Maze', 'Lookback', 'Zoom', 'Google Forms'],
  ['Write three to five realistic tasks with success criteria.', 'Recruit participants and take their consent.',
   'Observe without helping, and note where users struggle.', 'Prioritise the issues, redesign and test again.'],
  'In testing, four of five users miss the "Apply" button below the fold. Moving it up and making it sticky raises task completion.',
  ['Do not guide users or defend the design during a test.', 'Do not test only with teammates.', 'Do not try to fix everything at once; prioritise.'],
  'Run a 15-minute test of your checkout prototype with two users and list the findings by severity.',
  ['Why test with about five users per round?', 'What is the difference between moderated and unmoderated tests?', 'How do you prioritise findings?']),
M('AI-Powered Design Workflow', 'Use AI tools across research, ideation, visuals and documentation, responsibly.', '✨',
  ['AI can speed up every stage: research synthesis, ideation, copy, imagery, layouts and handoff notes.',
   'Text-to-image and text-to-UI tools let you explore many directions quickly.',
   'Designers stay accountable for quality, originality, accessibility and brand fit.',
   'Check the licence and usage rights of AI-generated assets and follow company policy.'],
  'AI design ke har step ko fast kar sakta hai: research, ideas, images aur layouts. Lekin quality, originality aur accessibility ki zimmedari designer ki hai.',
  ('AI design lab', ['Generate ten hero-image concepts, shortlist two and refine them by hand.',
   'Turn a written user flow into a first-draft UI, then rebuild it with your design system.',
   'Write a short note on what AI did and what you changed.']),
  ['Figma AI', 'Midjourney / DALL·E / Firefly', 'Text-to-UI tools', 'Claude / ChatGPT'],
  ['Decide where AI helps most in the current task.', 'Write clear prompts with brand, audience and constraints.',
   'Generate several options and critique them.', 'Refine by hand and check accessibility and brand fit.'],
  'An AI-generated illustration accidentally includes a real brand\'s logo. The designer spots it in review and regenerates the asset before publishing.',
  ['Do not publish AI assets without checking rights and hidden errors.', 'Do not upload confidential designs to unapproved tools.', 'Do not let AI flatten your brand into generic visuals.'],
  'Create a landing-page hero: use AI for concepts, then finish it in Figma with your own design system.',
  ['Name three design tasks AI can speed up.', 'Who is accountable for AI-assisted designs?', 'What should you check before publishing AI images?'], ai=True),
M('Designing AI Products & Conversational UX', 'Design chatbots, assistants and AI features that people understand and trust.', '🤖',
  ['Conversational UX designs the dialogue: greetings, prompts, replies, clarifying questions and hand-off to a human.',
   'AI is probabilistic, so design for uncertainty, mistakes and "I don\'t know".',
   'Trust grows with transparency: show sources, explain limits and let users correct or undo.',
   'Give users control: edit prompts, regenerate, give feedback and turn AI features off.'],
  'AI product design mein bharosa sabse zaroori hai. Sources dikhao, limits batao, aur galti sudharne ya insaan se baat karne ka option do.',
  ('Patterns for AI interfaces', ['Suggested prompts, so users know what they can ask.',
   'Streaming replies with source citations.',
   'Thumbs up/down feedback and a clear "Talk to a person" option.']),
  ['Figma', 'FigJam', 'Voiceflow', 'Google PAIR Guidebook'],
  ['Define what the AI can and cannot do.', 'Script the main conversations and the failure paths.',
   'Design the UI for loading, uncertainty, errors and feedback.', 'Test with users, especially edge cases and misunderstandings.'],
  'A banking chatbot confidently gives a wrong interest rate. The redesign shows the source document, adds "Rates may change; please verify" and offers a human agent.',
  ['Do not pretend the AI is a human.', 'Do not hide that answers may be wrong.', 'Do not trap users in a bot with no way to reach a person.'],
  'Design the conversation flow and three key screens for an AI "loan-terms explainer".',
  ['Why design for AI uncertainty?', 'Name three trust-building patterns.', 'Why offer a hand-off to a person?'], ai=True),
M('UX Writing & Microcopy', 'Write clear labels, buttons, errors and onboarding text that help users act.', '✍️',
  ['UX writing is the text inside the interface: labels, buttons, hints, errors and empty states.',
   'Good microcopy is clear, concise, useful and consistent in tone.',
   'Error messages should say what happened and how to fix it, without blaming the user.',
   'Write in your audience\'s language; consider Hindi, Hinglish and local terms where appropriate.'],
  'UX writing matlab interface ke chhote shabd: button, error, hint. Clear, chhota aur madadgaar likho, aur user ko blame mat karo.',
  ('AI as a copy partner', ['Generate five versions of a button or error message and test the best.',
   'Ask AI to adapt tone or translate, then review with a native speaker.',
   'Keep a word list so AI-written copy stays consistent.']),
  ['Figma', 'Content style guide', 'Claude / ChatGPT'],
  ['Understand the user\'s goal at that moment.', 'Write the simplest possible version.',
   'Check tone, consistency and length.', 'Test the copy with users and refine it.'],
  'An error says "Error 422: Invalid entity". Rewriting it as "PAN must be 10 characters, like ABCDE1234F" cuts failed submissions.',
  ['Do not use technical jargon in user messages.', 'Do not blame users ("You entered wrong data").', 'Do not use vague buttons like "Submit" when "Apply for loan" is clearer.'],
  'Rewrite five confusing messages from apps you use.',
  ['What is microcopy?', 'What should a good error message include?', 'Why keep a word list?']),
M('Developer Handoff & Collaboration', 'Hand designs to developers clearly and work together until they ship.', '🤝',
  ['Handoff shares the specs: spacing, sizes, colours, typography, states and behaviour.',
   'Dev Mode and design tokens connect design decisions directly to code.',
   'Annotations explain interactions, edge cases, responsive behaviour and accessibility needs.',
   'Designers review the built product (design QA) before release.'],
  'Handoff mein developer ko saare specs, states aur behaviour clearly do. Release se pehle built product ka design QA zaroor karo.',
  ('AI between design and code', ['Design-to-code tools can generate starter code from Figma frames.',
   'AI can draft handoff notes and edge-case lists.',
   'Developers still adapt generated code to the real codebase, so stay involved.']),
  ['Figma Dev Mode', 'Storybook', 'Jira / Linear'],
  ['Organise the final screens and name the layers clearly.', 'Annotate states, interactions and responsive rules.',
   'Walk the developers through the flow and answer questions.', 'Do design QA on the built version and log the issues.'],
  'A developer builds only the default state of a form because error states were never designed. A handoff checklist that includes every state prevents it next time.',
  ['Do not hand off without states and edge cases.', 'Do not disappear after handoff.', 'Do not change designs silently after development has started.'],
  'Prepare a handoff page for your checkout prototype with annotations and all states.',
  ['What is included in a handoff?', 'What is design QA?', 'How can AI help with handoff?']),
M('Portfolio, Case Studies & Career Readiness', 'Build a portfolio that shows your process and prepare for design interviews.', '🎓',
  ['Recruiters look for process, problem solving and impact, not only final screens.',
   'A case study covers the problem, your role, research, ideas, design, testing, results and learnings.',
   'Two or three strong case studies beat ten shallow ones.',
   'Interviews include a portfolio walkthrough, a design challenge and behavioural questions.'],
  'Portfolio mein sirf sundar screens nahi, poora process dikhao: problem, research, design, testing aur result. Do-teen strong case studies kaafi hain.',
  ('Show your AI skills', ['Include one AI-feature case study, for example an AI assistant design.',
   'Explain how you used AI tools and how you checked their output.',
   'Show judgement: where you chose not to use AI, and why.']),
  ['Figma', 'Behance / Dribbble', 'Notion / Framer', 'LinkedIn'],
  ['Choose your two or three best projects.', 'Write each as a clear case study with visuals.',
   'Publish the portfolio and ask for feedback.', 'Practise a ten-minute walkthrough and a design challenge.'],
  'A portfolio shows only polished mockups. Adding research quotes, early sketches and test results helps recruiters understand the designer\'s thinking.',
  ['Do not show work you did not do.', 'Do not share client work without permission.', 'Do not skip the "why" behind your decisions.'],
  'Write a one-page case study for your best project and present it in five minutes.',
  ['What should a case study include?', 'Why are fewer, deeper case studies better?', 'How would you explain your use of AI?']),
]

UX_GLOSSARY = [
 ('Accessibility', 'Designing so people with disabilities can perceive, operate and understand a product.'),
 ('Auto layout', 'A Figma feature that makes frames resize with their content.'),
 ('Card sorting', 'A research method where users group content to reveal how they think.'),
 ('Component', 'A reusable UI element, such as a button, that updates everywhere it is used.'),
 ('Conversational UX', 'Design of dialogue-based interfaces such as chatbots and voice assistants.'),
 ('Design QA', 'Checking the built product against the design before release.'),
 ('Design system', 'A shared library of tokens, components and guidelines.'),
 ('Design token', 'A named value for a design decision, such as a colour or spacing size.'),
 ('Hallucination', 'A confident but incorrect answer produced by an AI model.'),
 ('Heuristic', 'A rule of thumb for judging usability, such as "visibility of system status".'),
 ('Information architecture', 'How content is organised, labelled and found.'),
 ('Journey map', 'A visual of each step, thought and feeling a user has while reaching a goal.'),
 ('Microcopy', 'Short interface text: labels, buttons, hints and error messages.'),
 ('Persona', 'A research-based profile representing a key user group.'),
 ('Prompt', 'The instruction and context given to an AI tool.'),
 ('Prototype', 'An interactive model of a design used for testing.'),
 ('Usability testing', 'Watching real users try real tasks to find problems.'),
 ('User flow', 'The sequence of steps a user takes to complete a task.'),
 ('WCAG', 'Web Content Accessibility Guidelines from the W3C.'),
 ('Wireframe', 'A simple layout showing structure and priority without visual styling.'),
]
UX_MCQ = [
 ('UX is mainly about…', ['Colours only', 'The overall experience of using a product', 'Writing code', 'Marketing campaigns'], 'B'),
 ('What contrast ratio does WCAG AA require for normal body text?', ['2:1', '3:1', '4.5:1', '10:1'], 'C'),
 ('Which is a good user-interview question?', ['A leading question', 'An open question about past behaviour', 'Only yes/no questions', 'A question about our price'], 'B'),
 ('A persona should be based on…', ['The designer\'s imagination', 'Research data', 'Stereotypes', 'AI output alone'], 'B'),
 ('Why use components in Figma?', ['To reuse elements and update them everywhere', 'To slow down work', 'To add more colours', 'For printing only'], 'A'),
 ('About how many users reveal most major problems in one usability-test round?', ['1', '5', '50', '500'], 'B'),
 ('Which is good practice when designing an AI chatbot?', ['Pretend to be human', 'Hide mistakes', 'Show sources and offer a hand-off to a person', 'Block user feedback'], 'C'),
 ('A good error message…', ['Blames the user', 'Shows only an error code', 'Explains what happened and how to fix it', 'Is as long as possible'], 'C'),
 ('Before publishing AI-generated images you should…', ['Do nothing', 'Check rights, hidden errors and brand fit', 'Add more filters', 'Upload them to every AI tool'], 'B'),
 ('A design token stores…', ['Passwords', 'Named design decisions such as colour and spacing', 'User data', 'Bug reports'], 'B'),
]
UX_REFS = [
 ('Figma Help Center', 'https://help.figma.com/'),
 ('W3C: Web Content Accessibility Guidelines (WCAG)', 'https://www.w3.org/WAI/standards-guidelines/wcag/'),
 ('Nielsen Norman Group: UX research articles', 'https://www.nngroup.com/articles/'),
 ('Material Design 3', 'https://m3.material.io/'),
 ('Apple Human Interface Guidelines', 'https://developer.apple.com/design/human-interface-guidelines/'),
 ('Google PAIR Guidebook: designing human-centred AI', 'https://pair.withgoogle.com/guidebook/'),
 ('Laws of UX', 'https://lawsofux.com/'),
 ('web.dev: accessibility', 'https://web.dev/learn/accessibility'),
]

BOOKS = [
 dict(slug='Finsang-Pro-Software-Development', track='SOFTWARE DEVELOPMENT', title1='SOFTWARE', title2='DEVELOPMENT',
      tagline='Website  •  App  •  Artificial Intelligence', motto='LEARN • BUILD • INNOVATE • GROW', cover='sd',
      intro='A practical course book for students, freshers and new professionals starting a career in software development. It covers websites, mobile apps and artificial intelligence, and every module shows how AI is changing the work.',
      ai_lead='AI is now part of every developer\'s job. This book teaches you to <b>use AI</b> to work faster, to <b>build with AI</b> by adding AI features to websites and apps, and to <b>build AI</b> with Python, machine learning, LLMs, RAG and agents.',
      ladder=[('Use AI', 'AI coding assistants, AI for debugging, documentation and learning.', 'Modules 1–10, 16'),
              ('Build with AI', 'Call AI APIs from your backend; add chat, search and smart features to web and mobile apps.', 'Modules 6, 13, 14'),
              ('Build AI', 'Python, data, machine learning, LLMs, RAG, agents and responsible AI.', 'Modules 11–16')],
      paths=[('Website', 'Modules 2–8, 17'), ('Mobile App', 'Modules 9–10'), ('Artificial Intelligence ✦', 'Modules 11–16')],
      mods=SD, gloss=SD_GLOSSARY, mcq=SD_MCQ, refs=SD_REFS,
      note='Technologies, tools, AI models and their pricing change quickly. Always check the latest official documentation before using a tool or library in a real project.'),
 dict(slug='Finsang-Pro-UI-UX-Design', track='UI/UX DESIGN', title1='UI/UX', title2='DESIGN',
      tagline='Research  •  Design  •  Prototype  •  AI', motto='LEARN • DESIGN • TEST • GROW', cover='ux',
      intro='A practical course book for students, freshers and new professionals starting a career in UI/UX design. It takes you from research to a job-ready portfolio, and every module shows how AI is changing design.',
      ai_lead='AI is transforming design in two ways. You will learn to <b>design with AI</b>, using AI tools for research, ideation, visuals and copy, and to <b>design for AI</b>: chatbots, assistants and AI features that people understand and trust.',
      ladder=[('Design with AI', 'AI for research synthesis, layout ideas, imagery, copy and handoff notes.', 'Modules 1–12, 15–16'),
              ('Design for AI', 'Conversational UX, AI states, transparency, feedback and human hand-off.', 'Modules 10, 14'),
              ('Lead with judgement', 'Ethics, accessibility, originality and knowing when not to use AI.', 'Modules 11, 13, 17')],
      paths=[('Research & Strategy', 'Modules 1–6'), ('Visual & Interaction Design', 'Modules 2–3, 7–12, 15–16'), ('AI Design ✦', 'Modules 13–14')],
      mods=UX, gloss=UX_GLOSSARY, mcq=UX_MCQ, refs=UX_REFS,
      note='Design tools, AI features and accessibility guidance change over time. Always check the latest official guidelines and your company\'s policies before applying them to a live product.'),
]

CSS = r'''
@page{size:210mm 297mm;margin:0}
:root{--navy:#1f2a44;--teal:#1a8a8a;--gold:#c8963e;--rule:#4a7bb7;--txt:#2e3440;--mut:#6b7280;--recap:#edf1f8;--ai1:#5b3df5;--ai2:#0fb5d4}
*{box-sizing:border-box;margin:0;padding:0}
body{font-family:'Noto Serif',Georgia,serif;color:var(--txt);font-size:13px;line-height:1.55;-webkit-print-color-adjust:exact;print-color-adjust:exact;background:#fff}
@media screen{body{background:#ccc;padding:20px 0}.page{margin:0 auto 20px}}
.page{position:relative;width:210mm;height:297mm;overflow:hidden;page-break-after:always;break-after:page;padding:18mm 19mm 22mm}
.page:last-child{page-break-after:auto;break-after:auto}
.rh{position:absolute;top:9mm;right:19mm;font-size:9px;font-weight:700;letter-spacing:.04em;color:var(--teal)}
.ft{position:absolute;left:0;right:0;bottom:9mm;text-align:center;font-size:9px;color:#7a8190}.ft b{font-size:12px;color:var(--navy);font-weight:400;margin-left:3px}
.mh{font-weight:700;font-size:13.5px;color:var(--navy);padding-bottom:5px;border-bottom:1.6px solid var(--rule);margin-bottom:12px;display:flex;justify-content:space-between;align-items:center}
h1{font-size:15px;color:var(--navy);margin:2px 0 6px}
.sub{font-size:14.5px;line-height:1.5;margin-bottom:10px}
.lbl{font-size:11px;font-weight:700;color:var(--teal);letter-spacing:.03em;margin:10px 0 5px;text-transform:uppercase}
.cc{display:grid;grid-template-columns:1fr 58mm;gap:7mm;align-items:start}
ul.b{padding-left:18px}ul.b li{margin:0 0 4px;font-size:12.6px}
.vis{border-radius:6px;height:41mm;display:grid;place-items:center;font-size:62px;background:linear-gradient(135deg,#fde9c8,#dff1f1);box-shadow:inset 0 0 0 1px rgba(0,0,0,.05)}
.vis.ai{background:radial-gradient(circle at 30% 30%,#8f7bff,#3b1fb8 55%,#0b6f8a)}
.cap{font-size:10px;font-style:italic;text-align:center;margin-top:4px;color:#555}
.recap{background:var(--recap);padding:7px 10px;margin:10px -3mm 0;font-size:12.6px}.recap b{color:var(--gold);margin-right:6px}
.ais{margin-top:12px;border-radius:9px;padding:12px 14px;color:#fff;background:linear-gradient(130deg,#170d3d 0%,#2d1680 55%,#0a4f66 100%)}
.ais .k{font-family:'Noto Sans',sans-serif;font-size:9.5px;font-weight:800;letter-spacing:.16em;color:#9fe9ff;text-transform:uppercase}
.ais h3{font-size:14px;margin:2px 0 6px}
.ais ul{padding-left:17px}.ais li{font-size:12px;margin-bottom:3px;color:rgba(255,255,255,.9)}
.badge{font-family:'Noto Sans',sans-serif;display:inline-block;font-size:9px;font-weight:800;letter-spacing:.08em;padding:2px 8px;border-radius:99px;background:linear-gradient(90deg,var(--ai1),var(--ai2));color:#fff;vertical-align:middle}
.chips span{display:inline-block;font-size:11px;padding:3px 9px;border:1px solid #cfd6e3;border-radius:99px;margin:0 5px 5px 0;background:#f7f9fc}
h2.s{font-size:13.5px;color:var(--navy);margin:12px 0 6px}
.step{margin-bottom:6px;font-size:13px}.step b{color:var(--gold)}
.ans{margin:5px 0 9px;font-size:12.5px}.ans span{display:inline-block;width:110mm;border-bottom:1px solid #333;margin-left:4px;height:12px}
.q{font-weight:700;font-size:12.8px;margin-top:7px}
.sig{font-size:12.5px;margin-top:10px}.sig span{display:inline-block;border-bottom:1px solid #333;height:12px;vertical-align:bottom}
p{margin-bottom:7px}
.aitip{margin-top:10px;border-left:3px solid var(--ai1);background:#f3f0ff;padding:7px 10px;font-size:12px}
/* cover */
.cover{text-align:center;padding-top:26mm}
.cover .k1{font-size:21px;font-weight:700;color:var(--teal);letter-spacing:.02em}
.cover .t{font-size:46px;font-weight:700;color:var(--navy);line-height:1.15;margin:4mm 0 3mm}
.cover .t2{font-size:17px;color:var(--gold);margin-bottom:6mm}
.hero{margin:0 auto;width:150mm;height:92mm;border-radius:4px;position:relative;overflow:hidden;background:linear-gradient(160deg,#dbe9ff 0%,#f4f7ff 55%,#ffe9c9 100%)}
.cover .motto{font-weight:700;font-size:13px;margin-top:5mm;color:var(--navy)}
.cover .prep{font-size:13px;margin-top:3mm;line-height:1.6}
.aied{display:inline-block;margin-top:5mm;font-family:'Noto Sans',sans-serif;font-size:11px;font-weight:800;letter-spacing:.14em;padding:6px 16px;border-radius:99px;color:#fff;background:linear-gradient(90deg,var(--ai1),var(--ai2))}
.toc .r{display:flex;gap:8px;padding:4.3px 0;font-size:13px}.toc .r b{color:var(--gold);width:25mm;flex:none}.toc .r .n{margin-left:auto;color:var(--mut)}
.lad{display:grid;grid-template-columns:repeat(3,1fr);gap:8px;margin:8px 0}
.lad div{border-radius:9px;padding:10px 11px;background:#f3f0ff;border:1px solid #d9cffd}.lad b{display:block;color:#2a1580;font-size:13.5px}.lad span{font-size:11.5px;display:block;margin:3px 0}.lad em{font-style:normal;font-family:'Noto Sans',sans-serif;font-size:9.5px;font-weight:800;color:var(--ai1);letter-spacing:.06em}
table{width:100%;border-collapse:collapse;font-size:12px;margin-top:4px}th{text-align:left;background:var(--navy);color:#fff;padding:6px 9px;font-size:11px}td{padding:6px 9px;border-bottom:1px solid #e3e6ee}
.gl p{margin-bottom:6px;font-size:12.6px}.gl b{color:var(--teal)}
.mcq .qq{font-weight:700;font-size:12.6px;margin-top:6px}.mcq ul{list-style:none;padding-left:14px;font-size:12px;display:grid;grid-template-columns:1fr 1fr;column-gap:8px}.mcq li:before{content:'• ';color:#555}
.ref p{margin-bottom:4px;font-size:12.4px}.ref b{display:block;font-size:12.6px}
/* cover art */
.win{position:absolute;background:#fff;border-radius:8px;box-shadow:0 10px 30px rgba(31,42,68,.18);overflow:hidden}
.win .bar{height:16px;background:#eef1f7;display:flex;gap:4px;align-items:center;padding-left:7px}.win .bar i{width:6px;height:6px;border-radius:50%;background:#f26b5b}.win .bar i+i{background:#f6c14d}.win .bar i+i+i{background:#4fc06d}
.code{font-family:Menlo,monospace;font-size:8.5px;line-height:1.7;padding:8px 10px;text-align:left;color:#333}
.c1{color:#7a3cff}.c2{color:#0a8f8f}.c3{color:#c8963e}.c4{color:#999}
.chip{position:absolute;border-radius:14px;color:#fff;font-family:'Noto Sans',sans-serif;font-weight:800;display:grid;place-items:center;background:linear-gradient(135deg,#6a3df5,#0fb5d4);box-shadow:0 10px 30px rgba(91,61,245,.45)}
'''

def page(inner, n, track, rh=True):
    return (f'<section class="page">' + (f'<div class="rh">FINSANG PRO &nbsp;|&nbsp; {E(track)}</div>' if rh else '') +
            inner + f'<div class="ft">{ORG} &nbsp;•&nbsp; Training Edition &nbsp;•<b>{n}</b></div></section>')

def cover_art(kind):
    if kind == 'sd':
        return '''<div class="hero">
<div class="win" style="left:9mm;top:12mm;width:88mm;height:62mm"><div class="bar"><i></i><i></i><i></i></div><div class="code">
<span class="c1">const</span> <span class="c2">ask</span> = <span class="c1">async</span> (question) =&gt; {<br>
&nbsp;&nbsp;<span class="c4">// call the AI model from the server</span><br>
&nbsp;&nbsp;<span class="c1">const</span> res = <span class="c1">await</span> fetch(<span class="c3">"/api/ask"</span>, {<br>
&nbsp;&nbsp;&nbsp;&nbsp;method: <span class="c3">"POST"</span>,<br>
&nbsp;&nbsp;&nbsp;&nbsp;body: JSON.stringify({ question })<br>
&nbsp;&nbsp;});<br>
&nbsp;&nbsp;<span class="c1">return</span> res.json();<br>};<br><br>
<span class="c4">&lt;!-- website · app · AI --&gt;</span><br>
&lt;<span class="c2">ChatBox</span> onSend={ask} /&gt;</div></div>
<div class="win" style="left:103mm;top:20mm;width:34mm;height:62mm;border-radius:12px"><div style="padding:8px 6px;font-family:'Noto Sans',sans-serif;font-size:7.5px;text-align:left">
<div style="background:#eef1f7;border-radius:8px;padding:5px;margin-bottom:5px">What is an EMI?</div>
<div style="background:linear-gradient(135deg,#6a3df5,#0fb5d4);color:#fff;border-radius:8px;padding:5px;margin-bottom:5px">An EMI is a fixed monthly payment of principal + interest…</div>
<div style="background:#eef1f7;border-radius:8px;padding:5px">Show my total repayment</div></div></div>
<div class="chip" style="left:84mm;top:58mm;width:26mm;height:26mm;font-size:18px">✦ AI</div>
<div style="position:absolute;left:10mm;bottom:5mm;font-size:26px">🌐 📱 🧠</div></div>'''
    return '''<div class="hero" style="background:linear-gradient(160deg,#f3ecff 0%,#f7f9ff 55%,#ffeccf 100%)">
<div class="win" style="left:9mm;top:10mm;width:92mm;height:66mm"><div class="bar"><i></i><i></i><i></i></div>
<div style="display:grid;grid-template-columns:22mm 1fr;height:100%"><div style="background:#f5f6fa;padding:6px;font-family:'Noto Sans',sans-serif;font-size:7px;text-align:left;line-height:2">Frames<br>▢ Home<br>▢ Checkout<br>◇ Button<br>◇ Input<br>◇ Chat bubble</div>
<div style="position:relative"><div style="position:absolute;left:6mm;top:5mm;width:26mm;height:44mm;border:1.5px solid #7a5cff;border-radius:8px;background:#fff">
<div style="height:9mm;background:#ede8ff;margin:3px;border-radius:4px"></div><div style="height:3px;background:#ddd;margin:5px 4px"></div><div style="height:3px;background:#ddd;margin:5px 4px;width:60%"></div>
<div style="height:6mm;background:linear-gradient(90deg,#6a3df5,#0fb5d4);margin:12px 4px 0;border-radius:4px"></div></div>
<div style="position:absolute;left:36mm;top:8mm;display:grid;grid-template-columns:repeat(3,7mm);gap:3px"><i style="height:7mm;background:#1f2a44;border-radius:3px"></i><i style="height:7mm;background:#1a8a8a;border-radius:3px"></i><i style="height:7mm;background:#c8963e;border-radius:3px"></i><i style="height:7mm;background:#6a3df5;border-radius:3px"></i><i style="height:7mm;background:#0fb5d4;border-radius:3px"></i><i style="height:7mm;background:#edf1f8;border-radius:3px"></i></div>
<div style="position:absolute;left:36mm;top:30mm;font-size:20px;font-weight:700;color:#1f2a44">Aa</div></div></div></div>
<div class="win" style="left:106mm;top:18mm;width:34mm;height:58mm;border-radius:12px"><div style="padding:8px 6px;font-family:'Noto Sans',sans-serif;font-size:7.5px;text-align:left">
<div style="background:#eef1f7;border-radius:8px;padding:5px;margin-bottom:5px">Explain my loan terms</div>
<div style="background:linear-gradient(135deg,#6a3df5,#0fb5d4);color:#fff;border-radius:8px;padding:5px;margin-bottom:4px">Here is a summary. Source: KFS p.2</div>
<div style="color:#888">👍 👎 · Talk to a person</div></div></div>
<div class="chip" style="left:88mm;top:60mm;width:26mm;height:26mm;font-size:18px">✦ AI</div>
<div style="position:absolute;left:10mm;bottom:4mm;font-size:24px">🎨 📐 🧪</div></div>'''

def build_book(b):
    pages, mods, track = [], b['mods'], b['track']
    n = len(mods)
    first_mod = 5
    gl_pg = first_mod + 2 * n
    # 1 cover
    pages.append(f'''<section class="page"><div class="rh">FINSANG PRO &nbsp;|&nbsp; {E(track)}</div><div class="cover">
<div class="k1">FINSANG PRO</div><div class="t">{E(b['title1'])}<br>{E(b['title2'])}</div>
<div class="t2">A Practical Learning &amp; Training Book<br><span style="font-size:14px;color:#555">{E(b['tagline'])}</span></div>
{cover_art(b['cover'])}
<div class="motto">{E(b['motto'])}</div><div class="aied">✦ AI-FIRST EDITION</div>
<div class="prep">Prepared by<br>{ORG}<br>Training Edition &nbsp;|&nbsp; November 2026</div></div>
<div class="ft">{ORG} &nbsp;•&nbsp; Training Edition &nbsp;•<b>1</b></div></section>''')
    # 2 welcome
    pages.append(page(f'''<div class="mh">Welcome to Finsang {E(track.title().replace("Ui/Ux","UI/UX"))}</div>
<p style="font-size:13.5px">{E(b['intro'])} Every module includes core concepts, a topic visual, an <b>AI spotlight</b>, a practical workflow, a real-world case study, a Hinglish recap and a knowledge check.</p>
<h2 class="s">How to Use This Book</h2>
<ol style="padding-left:20px;font-size:13px"><li>Understand the concepts before moving to the workflow.</li><li>Read the <span class="badge">✦ AI</span> spotlight in every module and try it hands-on.</li><li>Practise the activity in pairs or small teams.</li><li>Complete the knowledge check and ask your trainer for feedback.</li><li>Check the latest official documentation before using any tool in a live project.</li></ol>
<h2 class="s">Learning Paths in This Book</h2>
<table><tr><th>Path</th><th>Modules</th></tr>{''.join(f'<tr><td><b>{E(p)}</b></td><td>{E(m)}</td></tr>' for p, m in b['paths'])}</table>
<div class="aitip" style="margin-top:14px"><b>✦ AI-First Edition.</b> Modules marked <span class="badge">✦ AI MODULE</span> focus fully on artificial intelligence. Every other module also has an AI spotlight showing how AI is used in that topic today.</div>
<h2 class="s">Important Learning Note</h2>
<p>This is an educational resource. {E(b['note'])} Never paste confidential, client or personal data into AI tools that your organisation has not approved.</p>''', 2, track))
    # 3 contents
    rows = ''.join(f'<div class="r"><b>MODULE {i+1:02d}</b><span>{E(m["t"])}{" &nbsp;<span class=badge>✦ AI</span>" if m["ai"] else ""}</span><span class="n">{first_mod+2*i}</span></div>' for i, m in enumerate(mods))
    pages.append(page(f'''<div class="mh">Course Contents</div><div class="toc">
<div class="r"><b>INTRO</b><span>Why AI matters in this career</span><span class="n">4</span></div>{rows}
<div class="r"><b>REFERENCE</b><span>Glossary</span><span class="n">{gl_pg}</span></div>
<div class="r"><b>ASSESS</b><span>Final Knowledge Assessment</span><span class="n">{gl_pg+1}</span></div>
<div class="r"><b>REFERENCE</b><span>Answer Key &amp; Official Sources</span><span class="n">{gl_pg+2}</span></div></div>''', 3, track))
    # 4 AI page
    pages.append(page(f'''<div class="mh">Why AI Matters in This Career <span class="badge">✦ AI SPOTLIGHT</span></div>
<p style="font-size:14px">{b['ai_lead']}</p>
<h2 class="s">Your AI skills ladder</h2>
<div class="lad">{''.join(f'<div><b>{E(t)}</b><span>{E(d)}</span><em>{E(m)}</em></div>' for t, d, m in b['ladder'])}</div>
<div class="ais"><div class="k">✦ The rule we follow in every module</div><h3>AI drafts. You decide.</h3>
<ul><li>Treat every AI output (code, text, design or image) as a first draft that you must check.</li>
<li>Verify facts against official sources; AI can be confidently wrong ("hallucination").</li>
<li>Protect privacy: never share personal, client or confidential data with unapproved AI tools.</li>
<li>Be transparent: tell your team and users when and how AI was used.</li>
<li>Keep a human in control of decisions that affect people, money or safety.</li></ul></div>
<h2 class="s">Popular AI tools you will meet</h2>
<div class="chips">{''.join(f'<span>{E(t)}</span>' for t in (['Claude', 'ChatGPT', 'Gemini', 'GitHub Copilot', 'Claude Code', 'Cursor', 'Google Colab', 'Vector databases', 'n8n'] if b['cover']=='sd' else ['Figma AI', 'Claude', 'ChatGPT', 'Gemini', 'Midjourney', 'Adobe Firefly', 'Text-to-UI tools', 'AI research summarisers', 'Voiceflow']))}</div>
<div class="recap"><b>HINGLISH RECAP</b>AI aapka assistant hai, boss nahi. AI se kaam fast karo, lekin har output check karo, privacy ka dhyan rakho aur final decision khud lo.</div>''', 4, track))
    # modules
    for i, m in enumerate(mods):
        pg = first_mod + 2 * i
        badge = ' <span class="badge">✦ AI MODULE</span>' if m['ai'] else ''
        k = '✦ AI MODULE · HANDS-ON LAB' if m['ai'] else '✦ AI SPOTLIGHT · AI IN THIS MODULE'
        pages.append(page(f'''<div class="mh"><span>MODULE {i+1:02d}</span>{badge}</div>
<h1>{E(m['t'])}</h1><div class="sub">{E(m['sub'])}</div>
<div class="lbl">Core Concepts</div>
<div class="cc"><ul class="b">{''.join(f'<li>{E(c)}</li>' for c in m['concepts'])}</ul>
<div><div class="vis{' ai' if m['ai'] else ''}">{m['icon']}</div><div class="cap">Related topic visual</div></div></div>
<div class="recap"><b>HINGLISH RECAP</b>{E(m['recap'])}</div>
<div class="ais"><div class="k">{k}</div><h3>{E(m['aispot'][0])}</h3><ul>{''.join(f'<li>{E(x)}</li>' for x in m['aispot'][1])}</ul></div>
<div class="lbl">Tools You Will Use</div><div class="chips">{''.join(f'<span>{E(t)}</span>' for t in m['tools'])}</div>''', pg, track))
        pages.append(page(f'''<div class="mh">MODULE {i+1:02d} &nbsp;|&nbsp; PRACTICAL APPLICATION</div>
<h2 class="s" style="margin-top:0">Step-by-Step Workflow</h2>{''.join(f'<div class="step"><b>{j+1}.</b> {E(s)}</div>' for j, s in enumerate(m['steps']))}
<h2 class="s">Illustrative Case Study</h2><p>{E(m['case'])}</p>
<h2 class="s">Red Flags &amp; Common Mistakes</h2><ul class="b">{''.join(f'<li>{E(f)}</li>' for f in m['flags'])}</ul>
<h2 class="s">Practice Activity</h2><p>{E(m['practice'])}</p>
<h2 class="s">Knowledge Check</h2>{''.join(f'<div class="q">{j+1}. {E(q)}</div><div class="ans">Your answer:<span></span></div>' for j, q in enumerate(m['qs']))}
<div class="sig">Learner: <span style="width:45mm"></span> &nbsp;Date: <span style="width:25mm"></span> &nbsp;Trainer: <span style="width:35mm"></span></div>''', pg + 1, track))
    # glossary
    pages.append(page(f'''<div class="mh">{E(track.title().replace("Ui/Ux","UI/UX"))} Glossary</div><div class="gl">{''.join(f'<p><b>{E(t)}</b> — {E(d)}</p>' for t, d in b['gloss'])}</div>''', gl_pg, track))
    # assessment
    pages.append(page(f'''<div class="mh">Final Knowledge Assessment</div><div class="mcq">{''.join(f'<div class="qq">{i+1}. {E(q)}</div><ul>{"".join(f"<li>{L}. {E(o)}</li>" for L, o in zip("ABCD", opts))}</ul>' for i, (q, opts, a) in enumerate(b['mcq']))}</div>''', gl_pg + 1, track))
    # answers + refs
    key = ' | '.join(f'{i+1}-{a}' for i, (q, o, a) in enumerate(b['mcq']))
    pages.append(page(f'''<div class="mh">Answer Key &amp; Official Sources</div>
<h2 class="s" style="margin-top:0">Answer Key</h2><p>{key}</p>
<div class="aitip"><b>Trainer tip:</b> ask trainees to explain why they chose each answer, and to give one example of how they would check an AI tool's output in that topic.</div>
<h2 class="s">Official Reference &amp; Learning Sources</h2><div class="ref">{''.join(f'<p><b>{E(t)}</b>{E(u)}</p>' for t, u in b['refs'])}</div>
<p style="margin-top:8px">Always consult the latest official documentation and your organisation's policies before applying this material to a live project.</p>
<p>{ORG} &nbsp;|&nbsp; Finsang Pro</p>''', gl_pg + 2, track))
    return f'''<!doctype html><html lang="en"><head><meta charset="utf-8"><title>Finsang Pro · {E(track)}</title>
<link href="https://fonts.googleapis.com/css2?family=Noto+Serif:ital,wght@0,400;0,600;0,700;1,400&family=Noto+Sans:wght@600;800&display=swap" rel="stylesheet">
<style>{CSS}</style></head><body>{''.join(pages)}
<script>window.addEventListener('load',()=>{{const o=[...document.querySelectorAll('.page')].map((p,i)=>p.scrollHeight>p.clientHeight+1?i+1:0).filter(Boolean);document.body.setAttribute('data-overflow',o.join(','));}});</script></body></html>'''

def run(b):
    h = build_book(b)
    hp = os.path.join(HERE, b['slug'] + '.html'); open(hp, 'w').write(h)
    dom = subprocess.run([CHROME, '--headless', '--disable-gpu', '--virtual-time-budget=15000', '--dump-dom', 'file://' + hp], capture_output=True, text=True).stdout
    import re
    ov = re.search(r'data-overflow="([^"]*)"', dom)
    pdf = os.path.join(HERE, b['slug'] + '.pdf')
    subprocess.run([CHROME, '--headless', '--disable-gpu', '--no-pdf-header-footer', '--virtual-time-budget=20000', f'--print-to-pdf={pdf}', 'file://' + hp],
                   check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print('built', b['slug'], '| overflowing pages:', (ov.group(1) if ov else '?') or 'none')

if __name__ == '__main__':
    for b in BOOKS:
        run(b)
