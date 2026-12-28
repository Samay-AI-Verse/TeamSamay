"use client";

import React, { useMemo, useState } from "react";
import { ArrowLeft, TrendingUp } from "lucide-react";
import type { GrievanceSummaryItem } from "@/types/api";

const RESOLVED_STATUSES = new Set(["Resolved", "Closed"]);

export function MonthlyDailyLineChart({
  monthKey,
  monthLabel,
  metric,
  grievances,
  loading,
  onBack,
  onChangeMetric,
}: {
  monthKey: string; // e.g. "2026-12"
  monthLabel: string; // e.g. "Dec 2026"
  metric: "assigned" | "resolved";
  grievances: GrievanceSummaryItem[];
  loading: boolean;
  onBack: () => void;
  onChangeMetric: (m: "assigned" | "resolved") => void;
}) {
  const [mode, setMode] = useState<"daily" | "cumulative">("cumulative");
  const [hoverIdx, setHoverIdx] = useState<number | null>(null);

  const series = useMemo(() => {
    const [yrStr, moStr] = monthKey.split("-");
    const year = Number(yrStr) || new Date().getFullYear();
    const monthIdx = Math.max(0, Math.min(11, (Number(moStr) || 1) - 1));
    const daysInMonth = new Date(year, monthIdx + 1, 0).getDate();

    const buckets = Array.from({ length: daysInMonth }, (_, i) => {
      const day = i + 1;
      const key = `${year}-${String(monthIdx + 1).padStart(2, "0")}-${String(day).padStart(2, "0")}`;
      const shortDate = new Date(year, monthIdx, day).toLocaleDateString("en-IN", {
        day: "numeric",
        month: "short",
      });
      return { day, key, shortDate, daily: 0, cumulative: 0 };
    });

    const byKey = new Map(buckets.map((b) => [b.key, b]));
    for (const g of grievances) {
      if (metric === "resolved" && !RESOLVED_STATUSES.has(g.status)) continue;
      const k = (g.created_at || "").slice(0, 10);
      const b = byKey.get(k);
      if (b) b.daily += 1;
    }

    let running = 0;
    for (const b of buckets) {
      running += b.daily;
      b.cumulative = running;
    }
    return buckets;
  }, [monthKey, metric, grievances]);

  const totalCount = series.length ? series[series.length - 1].cumulative : 0;
  const activeDays = series.filter((s) => s.daily > 0).length;
  const peakPoint = series.reduce(
    (best, cur) => (cur.daily > best.daily ? cur : best),
    series[0] || { shortDate: "—", daily: 0, cumulative: 0, day: 1, key: "" }
  );

  // Chart geometry
  const W = 720;
  const H = 205;
  const PAD_L = 34;
  const PAD_R = 16;
  const PAD_T = 18;
  const PAD_B = 28;
  const plotW = W - PAD_L - PAD_R;
  const plotH = H - PAD_T - PAD_B;

  const valOf = (s: (typeof series)[number]) => (mode === "cumulative" ? s.cumulative : s.daily);
  const maxVal = Math.max(2, ...series.map(valOf));
  const yTicks = Array.from(new Set([0, Math.round(maxVal / 2), maxVal]));

  const xOf = (i: number) =>
    series.length > 1 ? PAD_L + (i / (series.length - 1)) * plotW : PAD_L + plotW / 2;
  const yOf = (v: number) => PAD_T + plotH - (v / maxVal) * plotH;

  const linePath = series
    .map((s, i) => `${i === 0 ? "M" : "L"} ${xOf(i).toFixed(1)} ${yOf(valOf(s)).toFixed(1)}`)
    .join(" ");

  const areaPath =
    series.length > 0
      ? `${linePath} L ${xOf(series.length - 1).toFixed(1)} ${(PAD_T + plotH).toFixed(1)} L ${xOf(0).toFixed(1)} ${(PAD_T + plotH).toFixed(1)} Z`
      : "";

  const accent = metric === "resolved" ? "#059669" : "#cf6d39";
  const gradId = `daily-line-grad-${metric}`;
  const activePoint = hoverIdx !== null ? series[hoverIdx] : null;
  const activeX = hoverIdx !== null ? xOf(hoverIdx) : 0;
  const activeY = activePoint ? yOf(valOf(activePoint)) : 0;

  // Keep floating tooltip inside chart horizontally
  const tooltipLeftPct =
    hoverIdx !== null && series.length > 1
      ? Math.min(76, Math.max(8, (hoverIdx / (series.length - 1)) * 100))
      : 50;

  return (
    <div className="space-y-3">
      {/* Top Controls Bar */}
      <div className="flex flex-wrap items-center justify-between gap-2">
        <div className="flex items-center gap-2">
          <button
            suppressHydrationWarning
            type="button"
            onClick={onBack}
            className="inline-flex items-center gap-1 rounded-full border border-[#d6cfc2] bg-[#faf8f4] px-2.5 py-1 text-[11px] font-semibold text-[#292524] transition hover:border-[#cf6d39] hover:text-[#b95c2b]"
          >
            <ArrowLeft className="h-3 w-3" />
            Monthly
          </button>
          <div className="flex items-center gap-1.5">
            <TrendingUp className="h-3.5 w-3.5" style={{ color: accent }} />
            <span className="text-xs font-bold text-[#161614]">{monthLabel} Daily Trend</span>
          </div>
        </div>

        <div className="flex flex-wrap items-center gap-1.5">
          {/* Cumulative vs Daily */}
          <div className="inline-flex rounded-full border border-[#e5ded2] bg-[#faf8f4] p-0.5 text-[10px]">
            {(["cumulative", "daily"] as const).map((m) => (
              <button
                key={m}
                suppressHydrationWarning
                type="button"
                onClick={() => setMode(m)}
                className={`rounded-full px-2.5 py-1 font-semibold capitalize transition ${
                  mode === m ? "bg-[#24221f] text-white" : "text-[#78716c]"
                }`}
              >
                {m}
              </button>
            ))}
          </div>

          {/* Assigned vs Resolved */}
          <div className="inline-flex rounded-full border border-[#e5ded2] bg-[#faf8f4] p-0.5 text-[10px]">
            {(["assigned", "resolved"] as const).map((m) => (
              <button
                key={m}
                suppressHydrationWarning
                type="button"
                onClick={() => onChangeMetric(m)}
                className={`rounded-full px-2.5 py-1 font-semibold capitalize transition ${
                  metric === m ? "bg-[#24221f] text-white" : "text-[#78716c]"
                }`}
              >
                {m}
              </button>
            ))}
          </div>
        </div>
      </div>

      {/* Mini Trading-Style KPI Strip */}
      <div className="flex flex-wrap items-center gap-4 rounded-xl border border-[#ece5d8] bg-[#faf8f4] px-3.5 py-2 text-[11px]">
        <div>
          <span className="text-[#78716c]">Month Total: </span>
          <strong className="font-mono text-[#161614]">{totalCount}</strong>
        </div>
        <div>
          <span className="text-[#78716c]">Peak Day: </span>
          <strong className="font-mono text-[#161614]">
            {peakPoint.daily > 0 ? `${peakPoint.shortDate} (${peakPoint.daily})` : "—"}
          </strong>
        </div>
        <div>
          <span className="text-[#78716c]">Active Days: </span>
          <strong className="font-mono text-[#161614]">{activeDays}</strong>
        </div>
      </div>

      {/* Interactive Area / Line Chart */}
      {loading ? (
        <div className="h-[205px] animate-pulse rounded-xl bg-[#f3efe8]" />
      ) : (
        <div
          className="relative rounded-xl border border-[#ece5d8] bg-gradient-to-b from-white to-[#faf8f4]/60 p-1"
          onMouseLeave={() => setHoverIdx(null)}
        >
          <svg viewBox={`0 0 ${W} ${H}`} className="h-[205px] w-full">
            <defs>
              <linearGradient id={gradId} x1="0" y1="0" x2="0" y2="1">
                <stop offset="0%" stopColor={accent} stopOpacity="0.28" />
                <stop offset="100%" stopColor={accent} stopOpacity="0.02" />
              </linearGradient>
            </defs>

            {/* Horizontal dashed grid lines + Y labels */}
            {yTicks.map((tv) => (
              <g key={`yg-${tv}`}>
                <line
                  x1={PAD_L}
                  y1={yOf(tv)}
                  x2={W - PAD_R}
                  y2={yOf(tv)}
                  stroke={tv === 0 ? "#dfd7c8" : "#eee8dc"}
                  strokeDasharray={tv === 0 ? undefined : "4 4"}
                  strokeWidth={1}
                />
                <text
                  x={PAD_L - 8}
                  y={yOf(tv) + 3.5}
                  textAnchor="end"
                  fill="#8e887f"
                  fontSize="10"
                  className="font-mono"
                >
                  {tv}
                </text>
              </g>
            ))}

            {/* X-axis day ticks */}
            {series.map((s, i) => {
              const show = s.day === 1 || s.day % 5 === 0 || i === series.length - 1;
              if (!show) return null;
              return (
                <text
                  key={`xl-${s.key}`}
                  x={xOf(i)}
                  y={H - 8}
                  textAnchor="middle"
                  fill="#8e887f"
                  fontSize="10"
                  className="font-mono"
                >
                  {s.day}
                </text>
              );
            })}

            {/* Area fill & crisp line */}
            {areaPath && <path d={areaPath} fill={`url(#${gradId})`} />}
            {linePath && (
              <path
                d={linePath}
                fill="none"
                stroke={accent}
                strokeWidth={2.4}
                strokeLinejoin="round"
                strokeLinecap="round"
              />
            )}

            {/* Non-zero day dots */}
            {series.map((s, i) =>
              s.daily > 0 ? (
                <circle
                  key={`dot-${s.key}`}
                  cx={xOf(i)}
                  cy={yOf(valOf(s))}
                  r={3}
                  fill="#ffffff"
                  stroke={accent}
                  strokeWidth={2}
                />
              ) : null
            )}

            {/* Interactive vertical crosshair & glowing hover dot */}
            {activePoint && (
              <>
                <line
                  x1={activeX}
                  y1={PAD_T}
                  x2={activeX}
                  y2={PAD_T + plotH}
                  stroke={accent}
                  strokeWidth={1}
                  strokeDasharray="3 3"
                  strokeOpacity={0.7}
                />
                <circle cx={activeX} cy={activeY} r={8} fill={accent} fillOpacity={0.18} />
                <circle cx={activeX} cy={activeY} r={4.5} fill={accent} stroke="#fff" strokeWidth={2} />
              </>
            )}

            {/* Invisible hover columns for smooth scrubbing like a trading chart */}
            {series.map((s, i) => (
              <rect
                key={`hit-${s.key}`}
                x={xOf(i) - plotW / Math.max(1, series.length) / 2}
                y={PAD_T}
                width={plotW / Math.max(1, series.length)}
                height={plotH}
                fill="transparent"
                className="cursor-crosshair"
                onMouseEnter={() => setHoverIdx(i)}
                onClick={() => setHoverIdx(i)}
              />
            ))}
          </svg>

          {/* Floating Trading Tooltip */}
          {activePoint && (
            <div
              className="pointer-events-none absolute top-2 -translate-x-1/2 rounded-xl border border-[#dfd7c8] bg-[#1e1d1a]/95 px-3 py-2 text-[11px] text-white shadow-lg backdrop-blur-xs"
              style={{ left: `${tooltipLeftPct}%` }}
            >
              <p className="font-mono text-[10px] font-semibold text-[#d6cfc2]">
                {activePoint.shortDate}
              </p>
              <div className="mt-1 flex items-center justify-between gap-4">
                <span className="text-[#c7c0b6]">Daily</span>
                <span className="font-mono font-bold">{activePoint.daily}</span>
              </div>
              <div className="flex items-center justify-between gap-4">
                <span className="text-[#c7c0b6]">Cumulative</span>
                <span className="font-mono font-bold" style={{ color: accent === "#cf6d39" ? "#f2aa82" : "#6ee7b7" }}>
                  {activePoint.cumulative}
                </span>
              </div>
            </div>
          )}
        </div>
      )}
    </div>
  );
}
