const { chromium } = require('playwright');

(async () => {
    const browser = await chromium.launch({ headless: true });
    const page = await browser.newPage({
        viewport: { width: 1200, height: 1200 }
    });
    
    await page.goto('file:///tmp/varritech-content/open-weights-deploy/assets/post.html', {
        waitUntil: 'networkidle'
    });
    
    // Wait for fonts to load
    await page.waitForTimeout(2000);
    
    await page.screenshot({
        path: '/tmp/varritech-content/open-weights-deploy/assets/post.png',
        type: 'png',
        scale: 'device'
    });
    
    await browser.close();
    console.log('Screenshot saved to post.png');
})();
