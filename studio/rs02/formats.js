// 12.8 × 7.2 inches: 300 ppi at 4K or 600 ppi at 8K, always edge to edge.
// Embed the browser JPEG stream directly. Offsets and lengths count bytes.
function photoPDF(jpeg,width,height){
  const parts=[], offsets=[0];
  let bytes=0;
  const encoder=new TextEncoder();
  function append(value){
    const part=typeof value==='string'?encoder.encode(value):value;
    bytes+=part.size??part.byteLength;
    parts.push(part);
  }
  function object(dict,stream){
    offsets.push(bytes);
    append(offsets.length-1+' 0 obj\n<< '+dict);
    if(stream){
      append(' /Length '+stream.size+' >>\nstream\n');
      append(stream);
      append('\nendstream');
    }else append(' >>');
    append('\nendobj\n');
  }
  append('%PDF-1.4\n%');
  append(new Uint8Array([226,227,207,211,10]));
  object('/Type /Catalog /Pages 2 0 R');
  object('/Type /Pages /Count 1 /Kids [3 0 R]');
  object('/Type /Page /Parent 2 0 R /MediaBox [0 0 921.6 518.4] '+
    '/Resources << /XObject << /Photo 4 0 R >> >> /Contents 5 0 R');
  object('/Type /XObject /Subtype /Image /Width '+width+' /Height '+height+
    ' /ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /DCTDecode',jpeg);
  object('',new Blob(['q\n921.6 0 0 518.4 0 0 cm\n/Photo Do\nQ']));
  const start=bytes;
  append('xref\n0 '+offsets.length+'\n0000000000 65535 f \n');
  for(const offset of offsets.slice(1))append(String(offset).padStart(10,'0')+' 00000 n \n');
  append('trailer\n<< /Size '+offsets.length+' /Root 1 0 R >>\nstartxref\n'+start+'\n%%EOF\n');
  return new Blob(parts,{type:'application/pdf'});
}

export async function encodePhoto(canvas,format,quality){
  const mime=format==='png'?'image/png':'image/jpeg';
  const blob=await new Promise(resolve=>canvas.toBlob(resolve,mime,format==='pdf' ? .95 : quality));
  if(!blob||blob.type!==mime)throw new Error('Unsupported encoder: '+mime);
  return format==='pdf'?photoPDF(blob,canvas.width,canvas.height):blob;
}
