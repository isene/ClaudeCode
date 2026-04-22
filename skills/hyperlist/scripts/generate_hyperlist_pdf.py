#!/usr/bin/env python3
"""
HyperList to PDF Converter
Converts .hl files to PDF with proper syntax coloring matching the TUI and Vim plugin
Uses tokenizer approach to avoid nested HTML tags
"""

import re
from reportlab.lib import colors
from reportlab.lib.pagesizes import landscape, A4
from reportlab.lib.units import cm
from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, PageBreak
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.lib.enums import TA_LEFT
import sys

# HyperList color scheme (matching TUI "normal" theme - adjusted for readability)
HL_COLORS = {
    "red": "#CC0000",        # Dark red - properties/dates
    "green": "#00AA00",      # Dark green - qualifiers/checkboxes
    "blue": "#0000CC",       # Dark blue - operators
    "magenta": "#AA00AA",    # Dark magenta - references
    "cyan": "#00AAAA",       # Dark cyan - parentheses/quotes
    "yellow": "#AA8800",     # Dark yellow - substitutions
    "orange": "#CC5500",     # Dark orange - tags
}


def escape_html(text):
    """Escape HTML special characters"""
    return (text.replace('&', '&amp;')
                .replace('<', '&lt;')
                .replace('>', '&gt;')
                .replace('"', '&quot;'))


def get_indent_level(line):
    """Calculate indentation level from tabs, spaces, or *"""
    indent = 0
    i = 0
    while i < len(line):
        if line[i] == '\t' or line[i] == '*':
            indent += 1
            i += 1
        elif line[i] == ' ':
            # Count consecutive spaces - 2 spaces = 1 indent level
            space_count = 0
            while i < len(line) and line[i] == ' ':
                space_count += 1
                i += 1
            indent += space_count // 2
            break  # Stop after processing leading spaces
        else:
            break
    return indent


class ColoredSegment:
    """Represents a colored segment of text"""
    def __init__(self, text, color=None, bold=False, italic=False, underline=False):
        self.text = text
        self.color = color
        self.bold = bold
        self.italic = italic
        self.underline = underline

    def to_html(self):
        """Convert to HTML with styling"""
        result = escape_html(self.text)

        if self.bold:
            result = f'<b>{result}</b>'
        if self.italic:
            result = f'<i>{result}</i>'
        if self.underline:
            result = f'<u>{result}</u>'
        if self.color:
            result = f'<font color="{self.color}">{result}</font>'

        return result


def tokenize_hyperlist(text):
    """
    Tokenize HyperList text into segments with colors
    Returns list of ColoredSegment objects
    """
    segments = []
    i = 0

    while i < len(text):
        matched = False

        # 1. Checkboxes [X], [O], [-], [ ], [_]
        if text[i:i+3] in ['[X]', '[x]', '[O]', '[-]', '[ ]', '[_]']:
            segments.append(ColoredSegment(text[i:i+3], HL_COLORS["green"], bold=(text[i:i+3] == '[O]')))
            i += 3
            matched = True

        # 2. Properties (Name: with space after colon)
        elif i == 0 or text[i-1] in ' \t':
            prop_match = re.match(r'([a-zA-Z][a-zA-Z0-9_\-() ./=]+):\s', text[i:])
            if prop_match and len(prop_match.group(1)) >= 2 and not prop_match.group(1).isupper():
                prop_text = prop_match.group()
                segments.append(ColoredSegment(prop_text, HL_COLORS["red"]))
                i += len(prop_text)
                matched = True

        # 3. Operators (ALL-CAPS: with or without space)
        if not matched and (i == 0 or text[i-1] in ' \t'):
            op_match = re.match(r'([A-Z][A-Z_\-() /=]*):\s*', text[i:])
            if op_match:
                op_text = op_match.group()
                segments.append(ColoredSegment(op_text, HL_COLORS["blue"]))
                i += len(op_text)
                matched = True

        # 4. Qualifiers [...] (but not checkboxes)
        if not matched and text[i] == '[':
            qual_match = re.match(r'\[([^\]]+)\]', text[i:])
            if qual_match and qual_match.group() not in ['[X]', '[x]', '[O]', '[-]', '[ ]', '[_]']:
                qual_text = qual_match.group()
                segments.append(ColoredSegment(qual_text, HL_COLORS["green"]))
                i += len(qual_text)
                matched = True

        # 5. Parentheses (...)
        if not matched and text[i] == '(':
            paren_match = re.match(r'\(([^)]*)\)', text[i:])
            if paren_match:
                paren_text = paren_match.group()
                segments.append(ColoredSegment(paren_text, HL_COLORS["cyan"]))
                i += len(paren_text)
                matched = True

        # 6. Quoted strings "..."
        if not matched and text[i] == '"':
            quote_match = re.match(r'"([^"]*)"', text[i:])
            if quote_match:
                quote_text = quote_match.group()
                segments.append(ColoredSegment(quote_text, HL_COLORS["cyan"]))
                i += len(quote_text)
                matched = True

        # 7. References <...> or <<...>>
        if not matched and text[i] == '<':
            ref_match = re.match(r'<{1,2}([^>]+)>{1,2}', text[i:])
            if ref_match:
                ref_text = ref_match.group()
                segments.append(ColoredSegment(ref_text, HL_COLORS["magenta"]))
                i += len(ref_text)
                matched = True

        # 8. Hash tags #tag
        if not matched and text[i] == '#':
            tag_match = re.match(r'#([a-zA-Z0-9.:_/&?%=+\-*]+)', text[i:])
            if tag_match:
                tag_text = tag_match.group()
                segments.append(ColoredSegment(tag_text, HL_COLORS["orange"]))
                i += len(tag_text)
                matched = True

        # 9. Text formatting *bold*, /italic/, _underline_
        if not matched and text[i] in '*/_' and (i == 0 or text[i-1] in ' \t'):
            if text[i] == '*':
                fmt_match = re.match(r'\*([^*]+)\*(\s|$)', text[i:])
                if fmt_match:
                    segments.append(ColoredSegment(fmt_match.group(1), bold=True))
                    i += len(fmt_match.group(1)) + 2
                    matched = True
            elif text[i] == '/':
                fmt_match = re.match(r'/([^/]+)/(\s|$)', text[i:])
                if fmt_match:
                    segments.append(ColoredSegment(fmt_match.group(1), italic=True))
                    i += len(fmt_match.group(1)) + 2
                    matched = True
            elif text[i] == '_':
                fmt_match = re.match(r'_([^_]+)_(\s|$)', text[i:])
                if fmt_match:
                    segments.append(ColoredSegment(fmt_match.group(1), underline=True))
                    i += len(fmt_match.group(1)) + 2
                    matched = True

        # 10. Semicolons
        if not matched and text[i] == ';':
            segments.append(ColoredSegment(';', HL_COLORS["green"]))
            i += 1
            matched = True

        # 11. Special keywords
        if not matched:
            keyword_match = re.match(r'\b(SKIP|END|EXAMPLE)\b', text[i:])
            if keyword_match:
                keyword_text = keyword_match.group()
                color = HL_COLORS["blue"] if keyword_text == "EXAMPLE" else HL_COLORS["magenta"]
                segments.append(ColoredSegment(keyword_text, color))
                i += len(keyword_text)
                matched = True

        # 12. Multi-line indicator + at start
        if not matched and i == 0 and text[i:i+2] == '+ ':
            segments.append(ColoredSegment('+', HL_COLORS["red"]))
            i += 1
            matched = True

        # 13. State/transition markers | and /
        if not matched and i == 0 and text[i:i+2] in ['| ', '/ ']:
            segments.append(ColoredSegment(text[i], HL_COLORS["green"]))
            i += 1
            matched = True

        # Default: regular text
        if not matched:
            segments.append(ColoredSegment(text[i]))
            i += 1

    return segments


def segments_to_html(segments):
    """Convert list of ColoredSegments to HTML"""
    return ''.join(seg.to_html() for seg in segments)


def parse_hyperlist(filepath):
    """Parse HyperList file and return structured items"""
    with open(filepath, 'r', encoding='utf-8') as f:
        lines = f.readlines()

    items = []
    for i, line in enumerate(lines, 1):
        # Skip config lines
        if re.match(r'^\(\(.+\)\)$', line.strip()):
            continue

        # Calculate indent
        indent = get_indent_level(line)

        # Remove leading tabs/stars/spaces but keep the rest
        text = line.lstrip('\t* ').rstrip('\n')

        items.append({
            'line_num': i,
            'indent': indent,
            'text': text,
            'is_empty': text.strip() == ''
        })

    return items


def find_block_end(items, start_index):
    """
    Find the end of a block starting at start_index.
    A block includes the item and all its descendants (items with higher indent).
    Returns the index of the last item in the block.
    """
    if start_index >= len(items) or items[start_index]['is_empty']:
        return start_index

    base_indent = items[start_index]['indent']
    end = start_index

    for j in range(start_index + 1, len(items)):
        if items[j]['is_empty']:
            continue
        if items[j]['indent'] <= base_indent:
            break
        end = j

    return end


def find_parent_index(items, index):
    """
    Find the parent of item at index (item with lower indent level).
    Returns the index of the parent, or the item itself if at top level.
    """
    if index >= len(items) or items[index]['is_empty']:
        return index

    item_indent = items[index]['indent']
    if item_indent == 0:
        return index

    # Search backwards for parent
    for j in range(index - 1, -1, -1):
        if items[j]['is_empty']:
            continue
        if items[j]['indent'] < item_indent:
            return j

    return index


def count_remaining_in_parent_block(items, index):
    """
    Count how many lines remain from index to the end of the parent's block.
    This includes the item at index and all following siblings and their children.
    """
    if index >= len(items) or items[index]['is_empty']:
        return 1

    item_indent = items[index]['indent']

    # Find where this sibling group ends (when we hit lower indent or end of file)
    parent_idx = find_parent_index(items, index)
    if parent_idx == index:
        # This is a top-level item, count its own block
        block_end = find_block_end(items, index)
        return block_end - index + 1

    # Find end of parent's block
    parent_block_end = find_block_end(items, parent_idx)
    return parent_block_end - index + 1


def count_remaining_siblings(items, index):
    """Count how many siblings remain after index (same indent level under same parent)"""
    if index >= len(items) or items[index]['is_empty']:
        return 0

    indent = items[index]['indent']
    count = 0

    for j in range(index, len(items)):
        if items[j]['is_empty']:
            continue
        if items[j]['indent'] < indent:
            # Hit parent level, stop
            break
        if items[j]['indent'] == indent:
            count += 1

    return count


def find_page_breaks(items, max_lines_per_page=36):
    """
    Find intelligent page break points that preserve context.
    Rules:
    1. Pages should start with high-level items (indent 0-1) when possible
    2. Never orphan 1-2 items (siblings or at end of document)
    3. Fill pages well - don't break too early
    4. HARD LIMIT: never exceed 44 lines per page (ReportLab auto-breaks at ~48-49)
    """
    breaks = []
    current_line = 0
    min_lines_per_page = 30  # Don't break before this many lines
    hard_max_lines = 44  # Absolute max before ReportLab auto-breaks

    i = 0
    while i < len(items):
        current_line += 1

        # Calculate remaining room on page
        remaining_room = hard_max_lines - current_line

        # Only start looking for breaks after minimum lines
        if current_line >= min_lines_per_page:
            # Look ahead for section headers (indent 0-1) or parallel sections (e.g., "Group N")
            section_break = None
            search_limit = min(i + remaining_room + 5, len(items))
            for j in range(i + 1, search_limit):
                if items[j]['is_empty']:
                    continue
                # High-level sections (indent 0-1)
                if items[j]['indent'] <= 1:
                    section_break = j
                    break
                # Parallel sections like "Group N" at indent 2
                if items[j]['indent'] == 2 and items[j]['text'].startswith('Group '):
                    section_break = j
                    break

            # Calculate how far ahead the section break is
            section_distance = section_break - i if section_break else 999

            # Decision logic
            best_break = None

            # If section break is within remaining room, use it
            if section_break is not None and section_distance <= remaining_room:
                best_break = section_break
            elif current_line >= max_lines_per_page - 3 or remaining_room <= 5:
                # We're close to limit, must break soon
                # Try to find lowest indent in remaining room
                best_indent = 999
                for j in range(i + 1, min(i + remaining_room + 1, len(items))):
                    if items[j]['is_empty']:
                        continue
                    if items[j]['indent'] < best_indent:
                        best_indent = items[j]['indent']
                        best_break = j

                # Last resort - break at next available item
                if best_break is None:
                    for j in range(i + 1, min(i + 5, len(items))):
                        if not items[j]['is_empty']:
                            best_break = j
                            break

                if best_break is None:
                    best_break = i + 1
            else:
                # Not close enough to limit yet, keep going
                i += 1
                continue

            # Check if break would orphan just 1-2 siblings
            # But skip this check for section headers (indent 0-1) or parallel sections (Group)
            is_section_header = (best_break < len(items) and
                                (items[best_break]['indent'] <= 1 or
                                 (items[best_break]['indent'] == 2 and items[best_break]['text'].startswith('Group '))))
            if best_break < len(items) and not is_section_header:
                remaining_siblings = count_remaining_siblings(items, best_break)
                if remaining_siblings > 0 and remaining_siblings <= 2:
                    # Would orphan too few siblings
                    # Find a higher-level parent to break before
                    check_idx = best_break
                    last_break_idx = breaks[-1] if breaks else 0
                    original_break = best_break

                    for _ in range(5):  # Walk up max 5 levels
                        parent_idx = find_parent_index(items, check_idx)
                        if parent_idx == check_idx or parent_idx <= last_break_idx:
                            break
                        # Check if breaking before this parent would work
                        block_end = find_block_end(items, parent_idx)
                        block_size = block_end - parent_idx + 1
                        lines_before_parent = parent_idx - last_break_idx
                        if lines_before_parent >= 15 and block_size <= max_lines_per_page:
                            best_break = parent_idx
                            break
                        check_idx = parent_idx

                    # If we couldn't find better break, include orphans on current page
                    # by moving break forward past the remaining siblings
                    if best_break == original_break:
                        # Find end of sibling group
                        sibling_indent = items[best_break]['indent']
                        for k in range(best_break, min(best_break + 10, len(items))):
                            if items[k]['is_empty']:
                                continue
                            if items[k]['indent'] < sibling_indent:
                                best_break = k
                                break
                        else:
                            best_break = min(best_break + remaining_siblings + 1, len(items))

            # Ensure we don't leave orphan lines at end of document
            remaining = len(items) - best_break
            if remaining > 0 and remaining < 10:
                best_break = len(items)

            # Ensure current page has enough content
            last_break = breaks[-1] if breaks else 0
            lines_on_page = best_break - last_break
            if lines_on_page >= 25 and best_break < len(items) and best_break not in breaks:
                breaks.append(best_break)
                current_line = 0
                i = best_break - 1
            # else: page too empty, continue without breaking

        i += 1

    return breaks


def wrap_long_line(text, indent_level, max_chars=120):
    """
    Wrap long lines using HyperList '+' continuation convention
    The '+' goes on the FIRST line that breaks
    Continuation lines have same indent + one space prefix
    Returns list of (line_text, extra_indent) tuples
    """
    # Calculate effective max chars accounting for indent
    indent_chars = indent_level * 2
    effective_max = max_chars - indent_chars

    if len(text) <= effective_max:
        return [(text, 0)]

    lines = []
    remaining = text
    first_line = True

    while remaining:
        if first_line:
            # First line: prefix with "+ " to indicate multi-line
            first_max = effective_max - 2  # Account for "+ " prefix
            if len(remaining) <= first_max:
                # Fits on one line after all, no + needed
                lines.append((remaining, 0))
                break

            # Find last space before limit
            break_point = remaining.rfind(' ', 0, first_max)
            if break_point == -1:
                break_point = first_max

            lines.append(('+ ' + remaining[:break_point], 0))
            remaining = remaining[break_point:].lstrip()
            first_line = False
        else:
            # Continuation lines: same indent + one space prefix (represented as extra_indent=1)
            cont_max = effective_max - 1  # Account for single space prefix
            if len(remaining) <= cont_max:
                lines.append((remaining, 1))
                break

            break_point = remaining.rfind(' ', 0, cont_max)
            if break_point == -1:
                break_point = cont_max

            lines.append((remaining[:break_point], 1))
            remaining = remaining[break_point:].lstrip()

    return lines


def create_pdf(filepath, output_path):
    """Create PDF from HyperList file"""
    # Parse the HyperList
    items = parse_hyperlist(filepath)

    # Setup PDF
    doc = SimpleDocTemplate(
        output_path,
        pagesize=landscape(A4),
        leftMargin=1*cm,
        rightMargin=1*cm,
        topMargin=1*cm,
        bottomMargin=1*cm
    )

    # Styles
    styles = getSampleStyleSheet()
    mono_style = ParagraphStyle(
        'HyperList',
        parent=styles['Code'],
        fontName='Courier',
        fontSize=9,
        leading=11,
        leftIndent=0,
        spaceAfter=0,
        alignment=TA_LEFT
    )

    # Build story
    story = []

    # Pre-process items to wrap long lines
    expanded_items = []
    for item in items:
        if item['is_empty']:
            expanded_items.append(item)
        else:
            wrapped_lines = wrap_long_line(item['text'], item['indent'])
            for j, (line_text, extra_space) in enumerate(wrapped_lines):
                expanded_items.append({
                    'line_num': item['line_num'],
                    'indent': item['indent'],
                    'extra_space': extra_space,  # 1 = add single space prefix for continuation
                    'text': line_text,
                    'is_empty': False,
                    'is_continuation': j > 0
                })

    page_breaks = find_page_breaks(expanded_items)

    for i, item in enumerate(expanded_items):
        if item['is_empty']:
            story.append(Spacer(1, 0.3*cm))
            continue

        # Calculate indent: 3 monospace characters per level
        # Courier at 9pt is ~5.4 points per character, so 3 chars = ~16 points
        indent_points = item['indent'] * 16 + item.get('extra_space', 0) * 5

        # Create a style with the correct indentation
        item_style = ParagraphStyle(
            f'HyperList_{i}',
            parent=mono_style,
            leftIndent=indent_points
        )

        # Apply syntax highlighting using tokenizer
        segments = tokenize_hyperlist(item['text'])
        colored_text = segments_to_html(segments)

        # Create paragraph with indent
        para = Paragraph(colored_text, item_style)
        story.append(para)

        # Add page break if this is a break point
        if i + 1 in page_breaks:
            story.append(PageBreak())

    # Build PDF
    doc.build(story)
    print(f"PDF created: {output_path}")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: python generate_hyperlist_pdf.py <input.hl> [output.pdf]")
        sys.exit(1)

    input_file = sys.argv[1]
    output_file = sys.argv[2] if len(sys.argv) > 2 else input_file.replace('.hl', '.pdf')

    create_pdf(input_file, output_file)
