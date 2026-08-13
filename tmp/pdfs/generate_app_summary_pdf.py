from reportlab.lib.pagesizes import letter
from reportlab.lib import colors
from reportlab.pdfgen import canvas
from reportlab.lib.units import inch

OUTPUT_PATH = "output/pdf/poolbright-app-summary.pdf"

c = canvas.Canvas(OUTPUT_PATH, pagesize=letter)
width, height = letter

left = 0.65 * inch
right = width - 0.65 * inch
top = height - 0.6 * inch
bottom = 0.55 * inch

# Header
c.setFillColor(colors.HexColor("#0B3D5C"))
c.rect(0, height - 0.95 * inch, width, 0.95 * inch, stroke=0, fill=1)
c.setFillColor(colors.white)
c.setFont("Helvetica-Bold", 18)
c.drawString(left, height - 0.58 * inch, "PoolBright App Summary")
c.setFont("Helvetica", 9)
c.drawRightString(right, height - 0.58 * inch, "Repository-based, 2026-03-02")

y = height - 1.12 * inch
line_gap = 12
section_gap = 7


def heading(text):
    global y
    c.setFillColor(colors.HexColor("#0B3D5C"))
    c.setFont("Helvetica-Bold", 11)
    c.drawString(left, y, text)
    y -= line_gap


def body_line(text, bullet=False, indent=0):
    global y
    c.setFillColor(colors.black)
    c.setFont("Helvetica", 9)
    x = left + indent
    if bullet:
        c.drawString(x, y, u"- " + text)
    else:
        c.drawString(x, y, text)
    y -= 10.5


heading("What It Is")
body_line("PoolBright is an iOS SwiftUI app, backed by a Cloudflare Workers API, for pool water")
body_line("chemistry management. It guides users through test inputs and returns dosing actions.")
y -= section_gap

heading("Who It\'s For")
body_line("Primary persona: pool owners/operators who maintain chlorine pools and want guided")
body_line("chemistry decisions.")
body_line("Persona split detail (homeowner vs. service tech): Not found in repo.")
y -= section_gap

heading("What It Does")
features = [
    "Runs a guided test flow (FC, pH, TA, CYA, water clarity) via finite-state chat.",
    "Calculates dosage recommendations with a pure rules engine (no LLM dependency).",
    "Shows pool status, weather readiness, and latest chemistry in a Home dashboard.",
    "Stores pools/readings locally with SwiftData; supports recent history and trend views.",
    "Queues offline mutations and syncs to API when connectivity returns.",
    "Supports guest mode plus email/password and Apple Sign In authentication.",
    "Gates advanced insights/features with entitlement and paywall checks.",
]
for item in features:
    body_line(item, bullet=True)
y -= section_gap

heading("How It Works (Architecture)")
arch = [
    "Client: SwiftUI app routes onboarding/auth/main flows; tabs: Home, Test, Insights, My Pools.",
    "Domain logic: TestChatViewModel FSM + InputParser -> DosageEngine -> DosageOutput/Status.",
    "Data layer: SwiftData models + repositories; SyncManager persists MutationRecord queue.",
    "Network path: APIClient sends auth/pool/reading requests; JWT/refresh tokens managed by AuthManager.",
    "Backend: Hono routes (/auth, /pools, /pools/:id/readings, /readings/:id), auth middleware,",
    "Drizzle ORM, Neon Postgres, and entitlement checks for paid actions.",
]
for item in arch:
    body_line(item, bullet=True)
y -= section_gap

heading("How To Run (Minimal)")
steps = [
    "iOS app: open PoolBright/PoolBright.xcodeproj in Xcode, select scheme PoolBright, run on simulator.",
    "API: cd api && npm install && npm run dev (Wrangler serves on localhost:8787).",
    "For full auth/email flows, configure API secrets: JWT_SECRET, DATABASE_URL, RESEND_API_KEY.",
    "Optional verification: xcodebuild test -scheme PoolBright -project PoolBright/PoolBright.xcodeproj",
]
for idx, step in enumerate(steps, start=1):
    body_line(f"{idx}. {step}")
y -= 4

heading("Evidence Snapshot")
body_line("PoolBright/PoolBright/PoolBrightApp.swift, App/ContentView.swift, App/MainTabView.swift")
body_line("Features/Test/TestChatViewModel.swift, Core/Engine/DosageEngine.swift, Core/Services/SyncManager.swift")
body_line("Core/Services/APIClient.swift, Core/Services/AuthManager.swift, api/src/index.ts, api/src/routes/*")
body_line("DEVELOPMENT.md, CLAUDE.md, api/package.json, api/wrangler.toml")

if y < bottom:
    raise RuntimeError(f"Content overflow detected: y={y:.2f}, bottom={bottom:.2f}")

c.showPage()
c.save()
print(OUTPUT_PATH)
