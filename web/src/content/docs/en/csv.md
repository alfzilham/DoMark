---
title: "CSV"
description: "One CSV file becomes one Markdown table."
group: formats
order: 10
---

## Result

The first row becomes the column headings. The file name becomes the heading above the table.

## What is recognised

- UTF-8, with or without BOM, and Windows-1252.
- Comma, semicolon or tab separators.

## Limits

> **Note**
>
> At most 5,000 rows and 60 columns. Anything beyond that is not exported and the result says so.
