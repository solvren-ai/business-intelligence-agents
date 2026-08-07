import ReactMarkdown from "react-markdown"
import remarkGfm from "remark-gfm"

export interface MarkdownReportCardProps {
  title: string
  subtitle?: string
  markdown: string
}

export function MarkdownReportCard({ title, subtitle, markdown }: MarkdownReportCardProps) {
  return (
    <div className="rounded-xl border dark:border-zinc-700 shadow-sm p-6 max-w-2xl mx-auto my-6 bg-white dark:bg-zinc-800">
      <div className="mb-4">
        <h3 className="text-xl font-bold dark:text-white">{title}</h3>
        {subtitle && <p className="text-sm text-gray-600 dark:text-zinc-400">{subtitle}</p>}
      </div>
      <div className="prose prose-sm dark:prose-invert max-w-none overflow-x-auto [&_table]:w-full [&_th]:text-left [&_th]:border-b [&_th]:p-2 [&_td]:p-2 [&_td]:border-b [&_td]:border-gray-100 dark:[&_td]:border-zinc-700 [&_h1]:text-lg [&_h2]:text-base [&_h3]:text-sm [&_ul]:list-disc [&_ul]:pl-5 [&_ol]:list-decimal [&_ol]:pl-5 [&_p]:my-2 [&_h1]:mt-4 [&_h2]:mt-4 [&_h3]:mt-3 [&_h1]:font-bold [&_h2]:font-bold [&_h3]:font-semibold dark:text-zinc-200">
        {markdown ? (
          <ReactMarkdown remarkPlugins={[remarkGfm]}>{markdown}</ReactMarkdown>
        ) : (
          <p className="text-gray-500 dark:text-zinc-400 text-center py-8">No report content</p>
        )}
      </div>
    </div>
  )
}
