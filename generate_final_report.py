import os
from docx import Document
from docx.shared import Pt, Inches, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml.ns import qn
from docx.oxml import OxmlElement

def add_page_border(doc):
    """Adds a professional single-line border to all pages."""
    for section in doc.sections:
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

def set_font(run, size=12, bold=False, underline=False):
    """Applies Times New Roman font settings."""
    run.font.name = 'Times New Roman'
    run.font.size = Pt(size)
    run.bold = bold
    run.underline = underline
    # Fix for Word not always picking up font name
    r = run._element.rPr.rFonts
    r.set(qn('w:ascii'), 'Times New Roman')
    r.set(qn('w:hAnsi'), 'Times New Roman')

def add_header_text(doc, text, size=14, bold=True):
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = p.add_run(text)
    set_font(run, size=size, bold=bold)
    return p

def add_content_text(doc, text, size=12, bold=False, justify=True):
    p = doc.add_paragraph(text)
    if justify:
        p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
    set_font(p.runs[0], size=size, bold=bold)
    return p

def create_report():
    doc = Document()
    
    # Global Border
    add_page_border(doc)

    # --- COVER PAGE ---
    for _ in range(2): doc.add_paragraph()
    
    add_header_text(doc, "Faculty of Computer Applications & Information Technology")
    add_header_text(doc, "Integrated Master of Computer Applications [iMSc.IT] Programme")
    add_header_text(doc, "Semester VIII")

    for _ in range(4): doc.add_paragraph()
    
    add_header_text(doc, "Project Report for", size=12, bold=False)
    add_header_text(doc, "221601801 Cross Platform Mobile App Development", size=16)

    for _ in range(3): doc.add_paragraph()
    
    add_header_text(doc, '"Echo" - A Modern Blog CMS', size=20)

    for _ in range(5): doc.add_paragraph()

    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = p.add_run("Submitted by:")
    set_font(run, size=12, bold=True, underline=True)

    add_header_text(doc, "Group No: [42]", size=12)
    add_header_text(doc, "Yash Modi, 202201619010159", size=12, bold=False)
    add_header_text(doc, "Nitya Modi, 202201619010046", size=12, bold=False)

    doc.add_page_break()

    # --- CERTIFICATE PAGE ---
    add_header_text(doc, "GLS UNIVERSITY", size=16)
    add_header_text(doc, "Faculty of Computer Applications & IT", size=14)
    add_header_text(doc, "iMSc.IT Programme", size=12)
    add_header_text(doc, "Ahmedabad", size=12)

    for _ in range(3): doc.add_paragraph()
    
    add_header_text(doc, "CERTIFICATE", size=16, bold=True)
    doc.add_paragraph().alignment = WD_ALIGN_PARAGRAPH.CENTER
    doc.paragraphs[-1].add_run("________________________________").bold = True

    for _ in range(2): doc.add_paragraph()

    cert_text = (
        "This is to certify that Yash Modi and Nitya Modi, Students of Semester- VIII iMSc.IT, "
        "FCAIT, GLS University have successfully completed the Project of \"Echo\" Blog CMS "
        "as a fulfillment of the study of Semester-VIII for the academic session 2025-26."
    )
    add_content_text(doc, cert_text)

    for _ in range(4): doc.add_paragraph()
    
    p = doc.add_paragraph("Date of Submission: ________________")
    set_font(p.runs[0])
    p = doc.add_paragraph("Project Guide - Name & Sign: ________________")
    set_font(p.runs[0])

    doc.add_page_break()

    # --- TABLE OF CONTENTS ---
    add_header_text(doc, "Table of Contents", size=16)
    for item in ["1. Introduction", "   1.1 Project Goal", "   1.2 Purpose", "   1.3 System Modules", "   1.4 How it Works", "2. Screenshots and Details", "3. Conclusion"]:
        p = doc.add_paragraph(item)
        set_font(p.runs[0])
    
    doc.add_page_break()

    # --- INTRODUCTION ---
    add_header_text(doc, "1. Introduction", size=14)
    
    add_header_text(doc, "1.1 Project Goal", size=12)
    goal_text = (
        "The primary objective of the Echo project is to develop a contemporary, highly responsive, "
        "and user-centric blogging platform. It aims to bridge the gap between complex web-based content "
        "management systems and simple note-taking apps by providing a professional environment where "
        "authors can publish their stories with ease. The project focuses on visual elegance, "
        "efficient data management, and a seamless user experience across different screen sizes."
    )
    add_content_text(doc, goal_text)

    add_header_text(doc, "1.2 Purpose", size=12)
    purpose_text = (
        "The purpose of this application is to empower creators by providing them with a robust toolset "
        "for digital publishing. In an era where information sharing is vital, Echo offers a secure "
        "and reliable architecture using Flutter and Firebase. It allows for real-time synchronization, "
        "ensuring that content is updated instantly across the platform. The system is designed to handle "
        "multiple authors, various categories, and provides an administrative layer for total platform control."
    )
    add_content_text(doc, purpose_text)

    add_header_text(doc, "1.3 System Modules", size=12)
    modules = [
        "Authentication Module: Handles secure user onboarding and session management using Firebase Auth.",
        "Discovery Feed Module: Uses advanced searching and category-based filtering to help readers find content.",
        "Authoring Module: A specialized editor that supports high-resolution cover images and structured content creation.",
        "Management Module: A profile-centric dashboard for authors to track their posts and update their settings.",
        "Administration Module: A comprehensive console for managing the entire user base and moderating stories."
    ]
    for m in modules:
        p = doc.add_paragraph(m, style='List Bullet')
        set_font(p.runs[0])

    add_header_text(doc, "1.4 How it Works", size=12)
    how_it_works = (
        "The technical architecture follows a clean, modular approach. The frontend is built with Flutter, "
        "utilizing the provider pattern for state management. When a user interacts with the app, "
        "requests are handled by the BlogService and UserService, which communicate with Google Firebase. "
        "Data is stored in Cloud Firestore as JSON-like documents. This allows for lightning-fast retrieval "
        "and offline persistence. Automated listeners in the app detect data changes and update the UI "
        "instantly without requiring a page refresh."
    )
    add_content_text(doc, how_it_works)

    doc.add_page_break()

    # --- SCREENSHOTS & DETAILS ---
    add_header_text(doc, "2. Screenshots and Details", size=14)
    doc.add_paragraph()

    # --- 2.1 USER SIDE SECTION ---
    add_header_text(doc, "2.1 User Side Interface", size=12, bold=True)
    p = doc.add_paragraph("This section showcases the features available to regular users and authors of the Echo platform.")
    p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
    set_font(p.runs[0], size=11)
    doc.add_paragraph()

    user_screens = [
        {
            "title": "Screenshot 1: Landing Page (Guest View)",
            "widgets": "Widgets: Scaffold, CustomScrollView, SliverAppBar, BlogCard, CategoryChip",
            "img": "screenshots/guest_home.png",
            "desc": "This screenshot displays the landing page when a user is not logged in. It features a modern, clean design with a direct 'Start Writing' call-to-action to encourage user engagement immediately. The interface uses a fluid grid system to display featured stories with beautiful shadows and rounded corners."
        },
        {
            "title": "Screenshot 2: Personalized Home Feed",
            "widgets": "Widgets: Sidebar, BlogGrid, FloatingActionButton, AdminNotifications, StreamBuilder",
            "img": "screenshots/user_home.png",
            "desc": "The logged-in view shows a personalized welcome message and refined navigation. It provides authors with quick access to common tasks and a curated list of top stories from the community. The use of a Sidebar ensures that all major navigation points are just one click away for a highly efficient workflow."
        },
        {
            "title": "Screenshot 3: Writing & Creating Stories",
            "widgets": "Widgets: AddBlogPage, TextField, CustomButton, Container, QuillEditor",
            "img": "screenshots/create_blog.png",
            "desc": "This image captures the content creation interface. It is designed to be distraction-free, allowing authors to focus on their title and image selection before diving into the main story details. The form-based layout is centered for maximum readability and uses elegant input fields with real-time validation."
        },
        {
            "title": "Screenshot 4: Author Profile & Analytics",
            "widgets": "Widgets: ProfilePage, CircleAvatar, ListView, StatCard, InkWell, FutureBuilder",
            "img": "screenshots/profile.png",
            "desc": "The author's dashboard serves as a personal hub. Here, creators can review their published stories and manage their profile details, ensuring they have full control over their digital presence. StatCards provide a quick glance at user metrics like total likes and published content using a modern, colorful tile design."
        }
    ]

    for i, s in enumerate(user_screens):
        # Header for the screen
        h = add_header_text(doc, s["title"], size=11)
        h.paragraph_format.keep_with_next = True
        h.paragraph_format.space_before = Pt(12)
        h.paragraph_format.space_after = Pt(2)
        
        # WIDGET SECTION
        w_p = doc.add_paragraph()
        w_p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        w_run = w_p.add_run(s["widgets"])
        set_font(w_run, size=9, bold=True)
        w_p.paragraph_format.keep_with_next = True
        w_p.paragraph_format.space_before = Pt(0)
        w_p.paragraph_format.space_after = Pt(4)
        
        if os.path.exists(s["img"]):
            # Increased size slightly for better visibility as requested
            doc.add_picture(s["img"], width=Inches(5.0))
            p_img = doc.paragraphs[-1]
            p_img.alignment = WD_ALIGN_PARAGRAPH.CENTER
            p_img.paragraph_format.keep_with_next = True
            p_img.paragraph_format.space_after = Pt(8)
        else:
            add_content_text(doc, f"[Screenshot Missing: {s['img']}]", justify=False)

        add_content_text(doc, s["desc"])

        # Control page breaks for User Side
        if (i + 1) % 2 == 0 and (i + 1) != len(user_screens):
            doc.add_page_break()

    doc.add_page_break()

    # --- 2.2 ADMIN SIDE INTERFACE ---
    add_header_text(doc, "2.2 Admin Side Interface", size=12, bold=True)
    p = doc.add_paragraph("This section showcases the administrative tools used to manage the platform's infrastructure, users, and performance metrics.")
    p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
    set_font(p.runs[0], size=11)
    doc.add_paragraph()

    admin_screens = [
        {
            "title": "Screenshot 5: Comprehensive Admin Overview",
            "widgets": "Widgets: AdminDashboardPage, StatCard, Sidebar, QuickActions",
            "img": "screenshots/admin_overview.png",
            "desc": "The admin dashboard provides a high-level summary of the entire Echo ecosystem. It displays real-time metrics for total users and live stories, along with quick actions for moderation and user review. The interface is designed for maximum oversight with a clean, professional layout."
        },
        {
            "title": "Screenshot 6: User Management Console",
            "widgets": "Widgets: AdminUsersPage, DataTable, UserActionButtons, SearchField",
            "img": "screenshots/admin_users.png",
            "desc": "The User Management tab allows administrators to view a detailed list of all registered platform participants. It features a robust DataTable with sorting and filtering capabilities, enabling admins to quickly identify, verify, or manage user accounts effectively."
        },
        {
            "title": "Screenshot 7: Platform Performance Analytics",
            "widgets": "Widgets: AnalyticsPage, LineCharts, BarGraphs, StatCards, DateRangePicker",
            "img": "screenshots/admin_analytics.png",
            "desc": "The Analytics view provides deep insights into platform engagement and growth. It uses interactive charts and graphs to visualize user trends, story performance, and discovery metrics, allowing administrators to make data-driven decisions for the platform."
        }
    ]

    for i, s in enumerate(admin_screens):
        h = add_header_text(doc, s["title"], size=11)
        h.paragraph_format.keep_with_next = True
        h.paragraph_format.space_before = Pt(14)
        h.paragraph_format.space_after = Pt(2)
        
        # WIDGET SECTION
        w_p = doc.add_paragraph()
        w_p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        w_run = w_p.add_run(s["widgets"])
        set_font(w_run, size=9, bold=True)
        w_p.paragraph_format.keep_with_next = True
        w_p.paragraph_format.space_before = Pt(0)
        w_p.paragraph_format.space_after = Pt(6)
        
        if os.path.exists(s["img"]):
            doc.add_picture(s["img"], width=Inches(5.2))
            p_img = doc.paragraphs[-1]
            p_img.alignment = WD_ALIGN_PARAGRAPH.CENTER
            p_img.paragraph_format.keep_with_next = True
            p_img.paragraph_format.space_after = Pt(10)

        add_content_text(doc, s["desc"])

        # Control page breaks for Admin Side
        if (i + 1) != len(admin_screens):
             doc.add_page_break()

    doc.add_page_break()

    # --- CONCLUSION ---
    add_header_text(doc, "3. Conclusion", size=14)
    conclusion_text = (
        "The Echo Blog CMS project has been a monumental success in demonstrating the capabilities of "
        "Flutter for web-based content management systems. Throughout the development lifecycle, "
        "we prioritized performance, security, and visual excellence to create a platform that stands out "
        "in the digital landscape. By integrating with Firebase, we achieved a serverless architecture "
        "that provides infinite scalability and real-time data persistence without the overhead of "
        "managing a traditional backend server. This approach allows authors to focus purely on creativity "
        "while the underlying infrastructure handles the heavy lifting of data storage and delivery.\n\n"
        "This project allowed us to explore advanced concepts in cross-platform mobile app development, "
        "including complex state management using Provider, custom widget creation for a premium UI/UX, "
        "and deep integration with cloud services like Firebase Authentication and Cloud Firestore. "
        "The 'Echo' platform not only meets its initial goals of enabling simple and beautiful story publishing "
        "but also sets a high standard for future extensions such as collaborative editing, advanced analytics, "
        "and integrated social features. Ultimately, Echo highlights our dedication to delivering high-quality, "
        "professional software solutions that empower users through elegant technology and modern engineering "
        "best practices. We are confident that the foundation laid here can support a thriving community of writers."
    )
    add_content_text(doc, conclusion_text)

    # Final Summary for extra detail
    add_header_text(doc, "Closing Note", size=12)
    add_content_text(doc, "We are proud to present this work as a culmination of our Semester VIII learning. The journey from a simple concept to a fully functional CMS has been incredibly rewarding and educational, providing us with invaluable experience in full-stack cloud-native development.")

    # Save
    filename = "Final_Project_Report_Echo_CMS_Ultimate_v2.docx"
    doc.save(filename)
    print(f"Success! Document saved as {filename}")

if __name__ == "__main__":
    create_report()
