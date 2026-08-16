const productionOverlay = document.getElementById('production-overlay');
const resultOverlay = document.getElementById('result-overlay');
const prodStage = document.getElementById('prod-stage');
const prodRecipe = document.getElementById('prod-recipe');
const prodDescription = document.getElementById('prod-description');
const prodProgressFill = document.getElementById('prod-progress-fill');
const prodProgressText = document.getElementById('prod-progress-text');
const prodGrade = document.getElementById('prod-grade');
const prodStatus = document.getElementById('prod-status');
const resultCard = resultOverlay.querySelector('.result-card');
const resultIcon = document.getElementById('result-icon');
const resultTitle = document.getElementById('result-title');
const resultSubtitle = document.getElementById('result-subtitle');
const resultBody = document.getElementById('result-body');
const resultFooter = document.getElementById('result-footer');

let hideTimer = null;
let currentSession = null;

function escapeHtml(text) {
    return String(text ?? '')
        .replace(/&/g, '&amp;')
        .replace(/</g, '&lt;')
        .replace(/>/g, '&gt;')
        .replace(/"/g, '&quot;');
}

function gradeLabel(grade) {
    if (grade === 'good') return { text: 'Good', className: 'grade-good' };
    if (grade === 'bad') return { text: 'Bad', className: 'grade-bad' };
    return { text: 'OK', className: 'grade-ok' };
}

function showProduction(data) {
    if (data && data.session) currentSession = data.session;
    clearTimeout(hideTimer);
    resultOverlay.classList.add('hidden');
    productionOverlay.classList.remove('hidden');

    prodStage.textContent = 'PREPARING';
    prodRecipe.textContent = escapeHtml(data.label || '');
    prodDescription.textContent = 'Checking ingredients...';
    prodProgressFill.style.width = '0%';
    prodProgressText.textContent = '0%';
    prodStatus.textContent = 'Press online';

    const g = gradeLabel(data.grade);
    prodGrade.textContent = g.text;
    prodGrade.className = 'prod-grade ' + g.className;

    if (data.grade === 'bad') {
        prodStatus.textContent = 'Warning: unstable calibration';
    } else if (data.grade === 'good') {
        prodStatus.textContent = 'Calibration optimal';
    } else {
        prodStatus.textContent = 'Calibration acceptable';
    }
}

function updateProduction(data) {
    if (!data) return;

    prodStage.textContent = escapeHtml(data.stage || '');
    prodDescription.textContent = escapeHtml(data.description || '');

    const pct = typeof data.progress === 'number' ? data.progress : 0;
    prodProgressFill.style.width = pct + '%';
    prodProgressText.textContent = pct + '%';

    const g = gradeLabel(data.grade);
    prodGrade.textContent = g.text;
    prodGrade.className = 'prod-grade ' + g.className;

    prodProgressFill.classList.remove('fill-good', 'fill-ok', 'fill-bad');
    prodProgressFill.classList.add('fill-' + (data.grade === 'good' ? 'good' : data.grade === 'bad' ? 'bad' : 'ok'));
}

function renderSuccessBody(data) {
    const lines = [
        `<strong>Item:</strong> ${escapeHtml(data.label || data.item || 'Pills')}`,
        `<strong>Quantity:</strong> ${data.batchSize || '?'} pills`,
        `<strong>Quality:</strong> ${escapeHtml(data.quality || 'Standard')}`,
        `<strong>Purity:</strong> ${data.purity || '?'}%`,
        `<strong>Batch ID:</strong> #${escapeHtml(data.batchId || 'unknown')}`,
    ];
    if (typeof data.pressCondition === 'number') {
        lines.push(`<strong>Press condition:</strong> ${data.pressCondition}%`);
    }
    return lines.join('<br>');
}

function renderFailureBody(data) {
    const lines = [];
    if (data.message) {
        lines.push(`<span style="color: var(--accent-bad)">${escapeHtml(data.message)}</span>`);
    }
    if (data.outcome) {
        lines.push(`<strong>Failure:</strong> ${escapeHtml(data.outcome)}`);
    }
    if (typeof data.recoverPct === 'number' && data.recoverPct > 0) {
        lines.push(`<strong>Recovered:</strong> ${data.recoverPct}% of ingredients`);
    }
    if (Array.isArray(data.recovered) && data.recovered.length > 0) {
        lines.push(`<strong>Recovered items:</strong> ${escapeHtml(data.recovered.join(', '))}`);
    }
    if (typeof data.damage === 'number') {
        lines.push(`<strong>Press damage:</strong> -${data.damage}%`);
    }
    if (typeof data.pressCondition === 'number') {
        lines.push(`<strong>Press condition:</strong> ${data.pressCondition}%`);
    }
    if (lines.length === 0) {
        lines.push('Production failed.');
    }
    return lines.join('<br>');
}

function showResult(data) {
    productionOverlay.classList.add('hidden');
    resultOverlay.classList.remove('hidden');
    resultCard.classList.remove('result-success', 'result-failure');

    clearTimeout(hideTimer);

    if (data && data.success) {
        resultCard.classList.add('result-success');
        resultIcon.textContent = '💊';
        resultTitle.textContent = 'BATCH COMPLETE';
        resultSubtitle.textContent = `${data.batchSize || '?'} × ${escapeHtml(data.label || data.item || 'Pills')}`;
        resultBody.innerHTML = renderSuccessBody(data);
        resultFooter.textContent = `Batch #${escapeHtml(data.batchId || 'unknown')}`;
    } else {
        resultCard.classList.add('result-failure');
        resultIcon.textContent = '⚠';
        resultTitle.textContent = 'BATCH FAILURE';
        resultSubtitle.textContent = escapeHtml(data && data.label ? data.label : 'Pill press');
        resultBody.innerHTML = renderFailureBody(data);
        resultFooter.textContent = 'Inspect the press before retrying';
    }

    hideTimer = setTimeout(() => {
        resultOverlay.classList.add('hidden');
    }, 7000);
}

function hideProduction(data) {
    if (data && data.session && currentSession && data.session !== currentSession) {
        return;
    }
    productionOverlay.classList.add('hidden');
    resultOverlay.classList.add('hidden');
}

window.addEventListener('message', function(event) {
    const msg = event.data || {};
    const data = msg.data || {};

    if (msg.type === 'showProduction') {
        showProduction(data);
    } else if (msg.type === 'productionUpdate') {
        updateProduction(data);
    } else if (msg.type === 'showResult') {
        showResult(data);
    } else if (msg.type === 'hideProduction') {
        hideProduction(data);
    }
});
