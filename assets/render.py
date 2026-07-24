from playwright.sync_api import sync_playwright
import time

with sync_playwright() as p:
    browser = p.chromium.launch(headless=True)
    page = browser.new_page(viewport={"width": 1200, "height": 1200})
    
    # Navigate to the HTML file
    page.goto('file:///tmp/varritech-content/open-weights-deploy/assets/post.html', wait_until='networkidle')
    
    # Wait for fonts to load
    time.sleep(2)
    
    # Take screenshot
    page.screenshot(path='/tmp/varritech-content/open-weights-deploy/assets/post.png', type='png', scale='device')
    
    browser.close()
    print('Screenshot saved to post.png')
