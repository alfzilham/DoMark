---
title: "DOCX"
description: "Word documents become structured Markdown."
group: formats
order: 7
---

## What is kept

- Headings from Word styles, estimated from font size and weight when styles are not used.
- Bold and italic text, links, lists and tables.
- Images, extracted to an assets folder.
- Bookmarked table of contents entries become Markdown links.
- Equations as one line of text, for example `(a)/(b)` and `x^2`.
- Comments, footnotes, endnotes, SmartArt text and inserted text from track changes.

## Limitations

- Font size and paragraph alignment are not exported.
- Complex equations, such as matrices, can lose their layout.
- Comment author names are not exported.

## Tables inside tables

> **Note**
>
> Nested tables are flattened into text inside the cell.
