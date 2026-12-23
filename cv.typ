// Compile with `typst compile --ignore-system-fonts cv.typ cv-typst.pdf`.
#let cv = json("resume.json")
#let person = cv.basics
#let ink = rgb("182839")
#let accent = rgb("095f60")
#let muted = rgb("435568")
#set document(title: person.name + " — " + person.label, author: person.name)
#set page(
  paper: "us-letter", margin: (x: 0.7in, top: 0.62in, bottom: 0.69in),
  footer: context text(size: 9.5pt, fill: muted)[
    #person.name #h(1fr) #counter(page).display("1 / 1", both: true)
  ],
)
#set text(font: "Libertinus Serif", size: 11.5pt, fill: ink, lang: "en")
#set par(leading: 0.61em, spacing: 0.68em)
#set list(indent: 3pt, body-indent: 6pt, tight: false, spacing: 5pt, marker: text(accent)[•])
#show link: set text(fill: accent)
#show heading.where(level: 1): it => block(above: 14pt, below: 8pt, sticky: true)[
  #text(size: 16pt, weight: "bold", fill: accent, it.body)
]
#let month(s) = {
  let parts = s.split("-")
  datetime(year: int(parts.at(0)), month: int(parts.at(1)), day: 1).display("[month repr:short] [year]")
}
#let period(job) = {
  let end = job.at("endDate", default: none)
  text(size: 10.5pt, fill: muted, month(job.startDate) + " – " + if end == none { "Present" } else { month(end) })
}
#let rule = block(above: 8pt, below: 10pt)[#line(length: 100%, stroke: 0.85pt + accent)]
#let roles(jobs) = block(above: 12pt, below: 5pt, breakable: false)[
  #for job in jobs {
    let summary = text(fill: muted, size: 10.5pt, job.summary)
    block(above: 4pt, below: 5pt)[
      #strong(job.position)
      #if job.summary.len() < 40 [· #summary]
      #h(1fr) #period(job)
      #if job.summary.len() >= 40 [\ #summary]
    ]
  }
  #let points = jobs.map(j => j.at("highlights", default: ())).flatten()
  #if points.len() > 0 { list(..points.map(p => [#p])) }
]
// Adjacent promotions on the same team share accomplishments, not dates.
#let experience(jobs) = {
  let groups = ()
  for job in jobs {
    if groups.len() > 0 and groups.last().last().company == job.company and groups.last().last().summary == job.summary {
      groups.last().push(job)
    } else {
      groups.push((job,))
    }
  }
  for (i, group) in groups.enumerate() {
    if i == 0 or groups.at(i - 1).first().company != group.first().company {
      heading(level: 1, group.first().company)
    }
    roles(group)
  }
}
#text(size: 30pt, weight: "bold", person.name)
#h(1fr) #text(fill: muted, person.location.city)
#v(5pt)
#link("mailto:" + person.email, person.email)
#for profile in person.profiles.filter(p => ("LinkedIn", "GitHub").contains(p.network)) [
  #h(5pt) · #h(5pt) #link(profile.url, profile.url.replace(regex("^https://(www\\.)?|/$"), ""))
]
#rule
#person.summary

#let current = cv.work.first().company
#let intern(job) = job.position.ends-with("Intern")
#experience(cv.work.filter(j => j.company == current and not intern(j)))
#pagebreak()
#text(size: 19pt, weight: "bold", person.name) #h(1fr) #link("mailto:" + person.email, person.email)
#rule
#set par(leading: 0.53em, spacing: 0.6em)
#experience(cv.work.filter(j => j.company != current and not intern(j)))

= Selected open-source contributions
#for project in cv.projects {
  block(above: 12pt, breakable: false)[
    #strong(project.name) #h(1fr)
    #text(size: 10.5pt)[
      #if "implementation" in project [#link(project.url)[RFC] · #link(project.implementation)[Implementation]] else [#link(project.url)[Pull request]]
      #if "documentation" in project [· #link(project.documentation)[Docs]]
    ]
    #v(3pt)
    #project.description
  ]
}

#if cv.at("publications", default: ()).len() > 0 {
  heading(level: 1, "Selected writing")
  if "guides" in cv {
    block(above: 5pt, below: 6pt)[
      *Microsoft docs:* #cv.guides.map(g => link(g.url, g.name)).join([ · ])
    ]
  }
  for article in cv.publications {
    block(above: 5pt, below: 5pt)[
      #link(article.url, article.name) #h(1fr) #text(size: 10.5pt, fill: muted, month(article.releaseDate))
    ]
  }
}

= Internships
#for job in cv.work.filter(intern) {
  block(above: 10pt, breakable: false)[
    #strong(job.company) · #job.position #h(1fr) #period(job)
    #v(3pt)
    #for point in job.highlights { par(point) }
  ]
}

= Education
#for degree in cv.education [
  #strong(degree.institution) · #degree.studyType, #degree.area #h(1fr) #degree.endDate.slice(0, 4) \
]
