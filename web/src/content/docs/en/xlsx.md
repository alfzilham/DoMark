---
title: "XLSX"
description: "Each sheet becomes a Markdown table."
group: formats
order: 9
---

## Result

Every exported sheet becomes its own table.

## Hidden sheets

- DoMark checks sheet visibility before converting.
- You choose: visible sheets only, or export hidden sheets too.
- Exported hidden sheets are labeled.
- If visibility cannot be checked, the conversion is cancelled.

## Cell content

Percentages, currencies and dates follow the cell format. Text in text boxes is written after the table.

## Limitations

Other number formats are written as raw values. Formulas are not recalculated.

## Old format

> **Note**
>
> .xls files are not accepted. Save them as .xlsx first.
