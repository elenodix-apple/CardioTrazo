const $ = id => document.getElementById(id);
const labels = {
  calidad: 'Calidad del registro', calibracion: 'Calibración y derivaciones', frecuencia: 'Frecuencia',
  ritmo: 'Ritmo', eje: 'Eje', intervalos: 'Intervalos', morfologia: 'Morfología y conducción',
  repolarizacion: 'Segmento ST y onda T', impresion: 'Impresión descriptiva', limitaciones: 'Límites y verificación'
};
const quality = { evaluable: 'Evaluable', parcial: 'Parcialmente evaluable', no_evaluable: 'No evaluable' };
const types = { jpg: 'image/jpeg', jpeg: 'image/jpeg', png: 'image/png', webp: 'image/webp', pdf: 'application/pdf' };
let selected;
let previewUrl;
let pending = false;
function sync() {
  $('analyze').disabled = pending || !selected || !$('consent').checked;
  $('demo').disabled = pending;
  $('file').disabled = pending;
  $('consent').disabled = pending;
}
function resetReport() {
  $('print').hidden = true;
  $('result').textContent = 'El informe mostrará la calidad del trazado, los hallazgos visibles y qué conviene verificar manualmente.';
}
function select(file) {
  if (pending) return;
  if (previewUrl) URL.revokeObjectURL(previewUrl);
  $('preview').removeAttribute('src');
  $('preview').hidden = true;
  $('filename').hidden = true;
  $('consent').checked = false;
  $('status').textContent = '';
  selected = null;
  resetReport();
  if (file) {
    const extension = file.name.split('.').pop().toLowerCase();
    const type = Object.hasOwn(types, extension) ? types[extension] : null;
    if (!type || !file.size || file.size > 10 * 1024 * 1024) {
      $('status').textContent = 'Selecciona un archivo JPG, PNG, WebP o PDF de hasta 10 MB.';
    } else {
      selected = { file, type };
      $('filename').textContent = file.name;
      $('filename').hidden = false;
      if (type.startsWith('image/')) {
        previewUrl = URL.createObjectURL(new Blob([file], { type }));
        $('preview').src = previewUrl;
        $('preview').hidden = false;
      }
    }
  }
  sync();
}
function showReport(report, demo) {
  const intro = document.createElement('p');
  intro.textContent = demo ? 'Caso ficticio · Ejemplo del formato del informe.' : 'Lectura generada por IA · Requiere verificación profesional.';
  intro.className = 'muted';
  const list = document.createElement('dl');
  for (const [key, label] of Object.entries(labels)) {
    const term = document.createElement('dt');
    const description = document.createElement('dd');
    term.textContent = label;
    description.textContent = key === 'calidad' ? quality[report[key]] : report[key];
    list.append(term, description);
  }
  $('result').replaceChildren(intro, list);
  $('print').hidden = false;
}
$('file').addEventListener('change', event => {
  select(event.target.files[0]);
  event.target.value = '';
});
$('preview').addEventListener('error', () => { $('preview').hidden = true; });
$('consent').addEventListener('change', sync);
$('drop').addEventListener('dragover', event => {
  event.preventDefault();
  if (!pending) $('drop').classList.add('drag');
});
$('drop').addEventListener('dragleave', () => $('drop').classList.remove('drag'));
$('drop').addEventListener('drop', event => {
  event.preventDefault();
  $('drop').classList.remove('drag');
  select(event.dataTransfer.files[0]);
});
document.querySelector('form').addEventListener('submit', async event => {
  event.preventDefault();
  if (pending || !selected || !$('consent').checked) return;
  pending = true;
  sync();
  resetReport();
  $('status').textContent = 'Procesando el trazado…';
  try {
    const response = await fetch('/api/analizar', {
      method: 'POST', headers: { 'Content-Type': selected.type, 'X-ECG-Consent': 'yes' }, body: selected.file
    });
    const data = await response.json();
    if (!response.ok) throw new Error(data.error);
    showReport(data.report, false);
    $('status').textContent = 'Informe disponible.';
  } catch (error) {
    $('status').textContent = error instanceof TypeError ? 'No se pudo conectar con el servidor local.' : error.message;
  } finally {
    pending = false;
    sync();
  }
});
$('demo').addEventListener('click', () => {
  $('status').textContent = '';
  showReport({
    calidad: 'parcial', calibracion: 'En este ejemplo ficticio solo se dispone de una tira de derivación II.',
    frecuencia: 'No evaluable sin una escala visible.', ritmo: 'Intervalos R–R aparentemente regulares.',
    eje: 'Requiere derivaciones de miembros adicionales.', intervalos: 'PR, QRS, QT y QTc no evaluables.',
    morfologia: 'La tira no permite evaluar progresión de R ni morfología en las 12 derivaciones.',
    repolarizacion: 'Evaluación regional de ST y T no disponible.',
    impresion: 'Tira parcial con regularidad aparente. El origen del ritmo requiere confirmación.',
    limitaciones: 'Revisar el registro completo con calibración, etiquetas y datos clínicos.'
  }, true);
});
$('print').addEventListener('click', () => window.print());

const sources = {
  tecnica: ['AHA/ACC/HRS · Técnica y registro', 'https://pubmed.ncbi.nlm.nih.gov/17349896/'],
  informes: ['AHA/ACC/HRS · Terminología de interpretación', 'https://doi.org/10.1016/j.hrthm.2007.01.028'],
  qt: ['AHA/ACCF/HRS · Segmento ST, onda T e intervalo QT', 'https://doi.org/10.1161/CIRCULATIONAHA.108.191096'],
  isquemia: ['AHA/ACCF/HRS · Isquemia e infarto', 'https://doi.org/10.1161/CIRCULATIONAHA.108.191098']
};
const topics = [
  ['Calidad y calibración', 'Comprueba etiquetas, cuadrícula, velocidad, ganancia y señal de calibración. Busca artefacto, ruido muscular, deriva de línea de base, recortes o saturación. A 25 mm/s, 1 mm son 40 ms. A 10 mm/mV, 1 mm son 0,1 mV. Ajusta ambos cálculos si cambia la escala.', 'tecnica'],
  ['Derivaciones y territorio', 'Compara II, III y aVF para la región inferior, I, aVL, V5 y V6 para la lateral y las precordiales V1 a V4 para cambios septales y anteriores. Verifica si falta alguna derivación o si la colocación de electrodos puede explicar un patrón atípico.', 'tecnica'],
  ['Frecuencia y regularidad', 'Si el ritmo es regular, divide 60 entre el intervalo RR en segundos. Con velocidad de 25 mm/s, puedes dividir 300 entre los cuadros grandes de un RR. Si es irregular, cuenta los QRS en un tramo de duración conocida y extrapola a un minuto.', 'tecnica'],
  ['Onda P y ritmo sinusal', 'Busca ondas P de aspecto consistente, típicamente positivas en II y negativas en aVR. Examina si cada P se relaciona con un QRS y si el intervalo PR es estable. Una tira corta limita la identificación del origen del ritmo.', 'informes'],
  ['Arritmias auriculares y ectopia', 'En fibrilación auricular busca irregularidad de los RR y ausencia de ondas P repetibles. En aleteo auricular busca actividad auricular organizada y repetitiva, a veces con conducción variable. Compara los latidos prematuros con el patrón basal y examina P y QRS.', 'informes'],
  ['Eje eléctrico', 'Usa el signo neto del QRS en I y aVF. Si I es positiva y aVF negativa, revisa II para distinguir una orientación izquierda todavía dentro del rango habitual de una desviación izquierda. Si hay complejos casi isoeléctricos, consigna la incertidumbre.', 'informes'],
  ['Conducción auriculoventricular y PR', 'Mide desde el inicio de P hasta el inicio del QRS. Compara PR sucesivos y busca ondas P sin QRS asociado o disociación auriculoventricular. Usa una tira larga si la relación P–QRS es difícil de establecer.', 'informes'],
  ['QRS y bloqueos de rama', 'Mide del inicio a la última deflexión del QRS. En un complejo ancho, revisa la morfología en V1 e I/V6. Considera el contexto de bloqueo de rama, preexcitación, ritmo ventricular o estimulación antes de interpretar los cambios secundarios en ST y T.', 'informes'],
  ['Progresión de R, ondas Q y voltajes', 'Compara la transición de R/S de V1 a V6. Describe ondas Q por derivación y contrasta registros previos. Los voltajes altos pueden orientar a hipertrofia, pero dependen de la edad, la constitución, la ganancia y el criterio utilizado.', 'informes'],
  ['QT y QTc', 'Mide desde el inicio del QRS hasta el final de T en una derivación en la que ese final se distinga. Documenta la derivación y la fórmula utilizada para corregir por frecuencia. La irregularidad, un QRS ancho o una onda U prominente pueden dificultar la interpretación.', 'qt'],
  ['Segmento ST, onda T e isquemia', 'Ubica el punto J y una línea de referencia estable. Describe magnitud, forma y distribución de los cambios, su presencia en derivaciones contiguas y posibles cambios recíprocos. Interpreta en conjunto con los síntomas, ECG previos y la evolución temporal.', 'isquemia'],
  ['Informe y límites de la lectura', 'Registra calidad, calibración, frecuencia, ritmo, eje, intervalos, morfología y repolarización. Identifica la fuente de cada medición y las partes que requieren comprobación. Una lectura descriptiva se integra con la evaluación clínica.', 'informes']
];
const topicNodes = topics.map(([title, copy, source]) => {
  const element = document.createElement('details');
  const heading = document.createElement('summary');
  const body = document.createElement('p');
  const link = document.createElement('a');
  heading.textContent = title;
  body.textContent = copy;
  [link.textContent, link.href] = sources[source];
  link.target = '_blank';
  link.rel = 'noopener noreferrer';
  element.append(heading, body, link);
  $('topics').append(element);
  return element;
});
const normalize = value => value.normalize('NFD').replace(/\p{Diacritic}/gu, '').toLowerCase();
$('search').addEventListener('input', event => {
  const query = normalize(event.target.value.trim());
  topicNodes.forEach((node, i) => { node.hidden = !normalize(topics[i].slice(0, 2).join(' ')).includes(query); });
  $('no-topics').hidden = topicNodes.some(node => !node.hidden);
});

const canvas = document.createElement('canvas');
canvas.width = 520;
canvas.height = 240;
$('trace').append(canvas);
const ctx = canvas.getContext('2d');
ctx.fillStyle = '#143e41';
ctx.fillRect(0, 0, 520, 240);
for (let i = 0; i <= 520; i += 10) {
  ctx.strokeStyle = i % 50 ? '#245052' : '#356468';
  ctx.beginPath();
  ctx.moveTo(i, 0);
  ctx.lineTo(i, 240);
  if (i <= 240) {
    ctx.moveTo(0, i);
    ctx.lineTo(520, i);
  }
  ctx.stroke();
}
ctx.strokeStyle = '#8cf5d7';
ctx.lineWidth = 3;
ctx.lineJoin = 'round';
ctx.beginPath();
ctx.moveTo(0, 130);
const beat = [[20,130],[29,121],[37,121],[46,130],[60,130],[67,143],[77,60],[86,164],[96,130],[116,130],[126,116],[138,113],[151,130],[170,130]];
for (let x = 0; x < 520; x += 170) {
  for (const [dx, y] of beat) ctx.lineTo(x + dx, y);
}
ctx.stroke();
