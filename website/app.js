const copyButton = document.querySelector("#copyButton");
const copyStatus = document.querySelector("#copyStatus");

copyButton?.addEventListener("click", async () => {
  const text = "-- Explore tools and game resources";
  try {
    await navigator.clipboard.writeText(text);
    copyButton.textContent = "Copied";
    copyStatus.textContent = "Copied to clipboard.";
    window.setTimeout(() => { copyButton.textContent = "Copy"; }, 1600);
  } catch {
    copyStatus.textContent = "Clipboard access is unavailable in this browser.";
  }
});