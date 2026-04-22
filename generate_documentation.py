import os
from docx import Document
from docx.shared import Pt, Inches
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml.ns import qn
from docx.oxml import OxmlElement

def add_border(section):
    """Add a single line border to the section/page."""
    sectPr = section._sectPr
    pgBorders = OxmlElement('w:pgBorders')
    pgBorders.set(qn('w:offsetFrom'), 'page')
    for border_name in ['top', 'left', 'bottom', 'right']:
        border = OxmlElement(f'w:{border_name}')
        border.set(qn('w:val'), 'single')
        border.set(qn('w:sz'), '4')  # 1/2 pt
        border.set(qn('w:space'), '24')
        border.set(qn('w:color'), 'auto')
        pgBorders.append(border)
    sectPr.append(pgBorders)

def set_font(run, name='Times New Roman', size=12):
    run.font.name = name
    run.font.size = Pt(size)
    r = run._element
    r.rPr.rFonts.set(qn('w:eastAsia'), name)

def create_documentation():
    doc = Document()
    
    # 1. Page Border (Global)
    for section in doc.sections:
        add_border(section)

    # --- COVER PAGE ---
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = p.add_run("Faculty of Computer Applications & Information Technology\nIntegrated Master of Computer Applications [iMSc.IT] Programme\nSemester VIII")
    set_font(run, size=14)
    run.bold = True

    for _ in range(5): doc.add_paragraph()

    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = p.add_run("Course Code & Title: 221601801\nCross Platform Mobile App Development")
    set_font(run, size=16)
    run.bold = True

    for _ in range(3): doc.add_paragraph()

    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = p.add_run('Project Title: "Echo" - A Modern Blog CMS')
    set_font(run, size=18)
    run.bold = True

    for _ in range(5): doc.add_paragraph()

    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = p.add_run("Submitted by:")
    set_font(run, size=12)
    run.bold = True
    run.underline = True

    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = p.add_run("Yash Modi (202201619010159)\nNitya Modi (202201619010046)\nGroup No: 42")
    set_font(run, size=12)

    doc.add_page_break()

    # --- CERTIFICATE PAGE ---
    # ... (skipping certificate details for brevity, keeping same logic)
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = p.add_run("CERTIFICATE")
    set_font(run, size=16)
    run.bold = True
    run.underline = True

    for _ in range(2): doc.add_paragraph()

    cert_text = (
        "This is to certify that Yash Modi and Nitya Modi, students of Semester-VIII iMSc.IT, "
        "FCAIT, GLS University have successfully completed the project titled \"Echo\" Blog CMS "
        "as a part of their academic curriculum for the academic year 2025-2026."
    )
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
    run = p.add_run(cert_text)
    set_font(run, size=12)

    for _ in range(4): doc.add_paragraph()
    doc.add_paragraph("Date of Submission: ____________")
    doc.add_paragraph("Project Guide - Name & Sign: ____________")
    doc.add_page_break()

    # --- TABLE OF CONTENTS ---
    p = doc.add_heading("Table of Contents", level=1)
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    set_font(p.runs[0], size=16)
    for item in ["1. Introduction", "2. Screenshots and Details", "3. Conclusion"]:
        p = doc.add_paragraph(item)
        set_font(p.runs[0])
    doc.add_page_break()

    # --- INTRODUCTION ---
    doc.add_heading("1. Introduction", level=1)
    doc.add_heading("1.1 Project Goal", level=2)
    p = doc.add_paragraph("The goal of this project is to create a simple yet powerful blogging platform 'Echo'. It allows users to read, write, and manage their stories easily using Flutter and Firebase.")
    set_font(p.runs[0])
    doc.add_heading("1.2 System Modules", level=2)
    for m in ["User Module", "Blog Module", "Admin Module", "Theme Module"]:
        p = doc.add_paragraph(m, style='List Bullet')
        set_font(p.runs[0])
    doc.add_page_break()

    # --- SCREENSHOTS & DETAILS ---
    doc.add_heading("2. Screenshots and Details", level=1)
    
    screens = [
        {
            "title": "2.1 Login & Authentication Screen",
            "widgets": "Widgets: LoginPage, FlutterForm, CustomTextField, PrimaryButton.",
            "desc": "Explanation: This screen provides a secure gateway for users to access their accounts. It features a clean, centered card layout with smooth validation.",
            "image": "screenshots/login_admin.png"
        },
        {
            "title": "2.2 Home Feed Page",
            "widgets": "Widgets: HomePage, BlogCard, IntegratedSearchFilter, CategoryChip.",
            "desc": "Explanation: The main feed serves as the discovery hub where users can browse stories. It uses a dynamic grid with real-time filtering.",
            "image": "screenshots/home_feed.png" # Placeholder name
        },
        {
            "title": "2.3 Create Story (Blog Editor)",
            "widgets": "Widgets: AddBlogPage, QuillEditor, CategoryDropdown.",
            "desc": "Explanation: This module provides a rich-text editing experience for authors. It includes fields for title, cover image, and category.",
            "image": "screenshots/add_blog.png"
        },
        {
            "title": "2.4 Admin Dashboard",
            "widgets": "Widgets: AdminDashboardPage, StatCard, DataTable.",
            "desc": "Explanation: Exclusive to admin users, this console provides analytics and moderation tools to manage platform content.",
            "image": "screenshots/dashboard.png"
        }
    ]

    for i, s in enumerate(screens):
        doc.add_heading(s["title"], level=2)
        p = doc.add_paragraph(s["widgets"])
        p.runs[0].bold = True
        set_font(p.runs[0])
        
        # Add actual image if exists, else placeholder
        img_path = s["image"]
        if os.path.exists(img_path):
            doc.add_picture(img_path, width=Inches(5.0))
            p = doc.add_paragraph()
            p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        else:
            doc.add_paragraph("\n[IMAGE PLACEHOLDER: Please add " + s["title"] + " here]\n")
        
        p = doc.add_paragraph(s["desc"])
        set_font(p.runs[0])
        
        if (i+1) % 2 == 0:
            doc.add_page_break()

    # --- CONCLUSION ---
    doc.add_heading("3. Conclusion", level=1)
    p = doc.add_paragraph("The 'Echo' project successfully demonstrates a full-featured blogging application. It achieves its goal of being user-friendly while providing essential tools for content creation.")
    set_font(p.runs[0])

    output_path = "Project_Report_Echo_Final_v2.docx"
    doc.save(output_path)
    print(f"Documentation saved to {os.path.abspath(output_path)}")

if __name__ == "__main__":
    create_documentation()
