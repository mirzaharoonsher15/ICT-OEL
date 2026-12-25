// Shows only the table rows that match the search box and the two lists.

const searchText = document.getElementById("searchText");
const searchDept = document.getElementById("searchDept");
const searchSection = document.getElementById("searchSection");
const resultCount = document.getElementById("resultCount");
const rows = document.querySelectorAll("#studentTable tbody tr");

function filterRows() {
  const text = searchText.value.trim().toLowerCase();
  const dept = searchDept.value;
  const section = searchSection.value;
  let found = 0;

  for (const row of rows) {
    const id = row.cells[0].textContent;
    const name = row.cells[1].textContent.toLowerCase();
    const rowDept = row.cells[3].textContent;
    const rowSection = row.cells[4].textContent;

    const textMatches = name.includes(text) || id.includes(text);
    const deptMatches = dept === "" || rowDept === dept;
    const sectionMatches = section === "" || rowSection === section;

    if (textMatches && deptMatches && sectionMatches) {
      row.style.display = "";
      found = found + 1;
    } else {
      row.style.display = "none";
    }
  }

  // textContent (not innerHTML) is used so typed text can never run as code
  resultCount.textContent = "Records found: " + found;
}

searchText.addEventListener("input", filterRows);
searchDept.addEventListener("change", filterRows);
searchSection.addEventListener("change", filterRows);
