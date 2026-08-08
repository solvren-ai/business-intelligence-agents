import { useState } from "react"
import { z } from "zod"
import { useComponent, useHumanInTheLoop } from "@copilotkit/react-core/v2"
import { MarkdownReportCard } from "@/components/generative-ui/MarkdownReportCard"
import { biLog, summarize } from "@/lib/debug"

const ReportPropsSchema = z.object({
  company: z.string().describe("The company the report is about"),
  report_markdown: z.string().describe("Full report content in Markdown"),
})

type ReportProps = z.infer<typeof ReportPropsSchema>

interface ConfirmAnalysisProps {
  status: "inProgress" | "executing" | "complete"
  respond?: (response: string) => void
  company?: string
}

function ConfirmAnalysisCard({ status, respond, company }: ConfirmAnalysisProps) {
  const [choice, setChoice] = useState<"confirmed" | "cancelled" | null>(null)

  if (choice) {
    return (
      <div className="rounded-2xl shadow-lg max-w-md w-full border dark:border-zinc-700 mx-auto mb-6 bg-white dark:bg-zinc-800 p-6 text-center">
        <div className="text-5xl mb-2">{choice === "confirmed" ? "🔍" : "❌"}</div>
        <p className="text-gray-600 dark:text-zinc-400">
          {choice === "confirmed" ? `Analyzing ${company}…` : "Analysis cancelled"}
        </p>
      </div>
    )
  }

  return (
    <div className="rounded-2xl shadow-lg max-w-md w-full border dark:border-zinc-700 mx-auto mb-6 bg-white dark:bg-zinc-800 p-6 text-center">
      <div className="text-5xl mb-3">📊</div>
      <h2 className="text-xl font-bold mb-2 dark:text-white">Analyze {company}?</h2>
      <p className="text-gray-600 dark:text-zinc-400 mb-4 text-sm">
        Runs a full research pipeline (financial + competitive analysis). Takes a few minutes.
      </p>
      {status === "executing" && (
        <div className="flex gap-3 justify-center">
          <button
            onClick={() => {
              biLog("confirm_analysis -> confirmed", { company })
              setChoice("confirmed")
              respond?.(`The user confirmed. Run the business analysis for ${company}.`)
            }}
            className="px-6 py-2 rounded-xl font-medium bg-blue-600 text-white hover:bg-blue-700 transition-all cursor-pointer"
          >
            Start analysis
          </button>
          <button
            onClick={() => {
              biLog("confirm_analysis -> cancelled", { company })
              setChoice("cancelled")
              respond?.("The user cancelled the analysis. Do not run it.")
            }}
            className="px-6 py-2 rounded-xl font-medium text-gray-600 dark:text-zinc-400 hover:bg-gray-100 dark:hover:bg-zinc-700 transition-all cursor-pointer"
          >
            Cancel
          </button>
        </div>
      )}
    </div>
  )
}

export const useBusinessIntelligence = () => {
  useComponent({
    name: "render_tai_report",
    description: "Render a Target Account Intelligence (TAI) report as a formatted card.",
    parameters: ReportPropsSchema,
    render: ({ company, report_markdown }: ReportProps) => {
      biLog("tool render_tai_report", { company, report: summarize(report_markdown) })
      return (
        <MarkdownReportCard
          title="Target Account Intelligence"
          subtitle={company}
          markdown={report_markdown}
        />
      )
    },
  })

  useComponent({
    name: "render_opportunity_report",
    description: "Render an opportunity/innovation report as a formatted card.",
    parameters: ReportPropsSchema,
    render: ({ company, report_markdown }: ReportProps) => {
      biLog("tool render_opportunity_report", {
        company,
        report: summarize(report_markdown),
      })
      return (
        <MarkdownReportCard
          title="Opportunity Report"
          subtitle={company}
          markdown={report_markdown}
        />
      )
    },
  })

  useHumanInTheLoop({
    name: "confirm_analysis",
    description:
      "Ask the user to confirm before running the slow, costly business analysis pipeline.",
    parameters: z.object({
      company: z.string().describe("The company to analyze"),
    }),
    render: ({ respond, status, args }) => {
      // The most useful single line in the whole flow: proves the agent reached
      // the gate, and shows whether the buttons are actually clickable — they
      // only render while status is "executing".
      biLog("tool confirm_analysis", {
        company: args.company,
        status,
        canRespond: typeof respond === "function",
      })
      return (
        <ConfirmAnalysisCard status={status} respond={respond} company={args.company} />
      )
    },
  })
}
