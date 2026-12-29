'use strict';
// Coordinates use the optical center of each glyph on a 1000 × 1540 sheet.
// Face 0 is Long Cang, face 1 Zhi Mang Xing. These are real selectable letters,
// including punctuation, in reading order. A mark is placed after the writing.
const assert=require('node:assert/strict');
const scenes=[
  // Illustration [center x, top, width], two lines and seal. A line has
  // [first x, first y, last x, last y, bend, nominal em, face, vertical].
  {art:[490,735,1120],lines:[[128,160,124,752,14,94,1,1],[291,310,292,787,-17,86,0,1]],stamp:[423,666]},
  {art:[480,803,1090],lines:[[103,303,513,215,29,88,0],[182,552,787,511,54,101,1]],stamp:[799,697]},
  {art:[496,800,1095],lines:[[121,271,477,191,36,81,0],[203,615,815,553,-57,97,1]],stamp:[771,723]},
  {art:[506,697,1190],lines:[[108,274,536,322,-54,90,0],[197,530,823,594,56,100,1]],stamp:[116,677]},
  {art:[456,716,1150],lines:[[372,152,382,753,-12,86,1,1],[171,341,167,1014,19,91,0,1]],stamp:[122,1177]},
  {art:[485,759,1140],lines:[[123,336,536,226,41,92,1],[235,655,810,525,-53,91,0]],stamp:[867,676]},
  {art:[460,736,1145],lines:[[369,153,349,713,16,91,0,1],[155,397,132,1068,-21,99,1,1]],stamp:[198,1184]},
  {art:[506,836,1050],lines:[[105,343,552,244,20,87,0],[142,620,820,563,-55,93,1]],stamp:[845,725]}
];
const hand={
  'spring-wish':{zh:'回家不用带好消息，你回来，就是好消息。',art:[455,716,1152],stamp:[142,1227],glyphs:[
    [421,139,128,1],[405,252,143,1],[408,370,73,0],[414,437,76,0],[399,507,80,0],[404,581,79,0],[403,655,70,0],[391,726,77,0],[436,751,56,0],
    [266,361,104,1],[255,463,120,1],[271,569,120,1],[310,614,64,0],
    [134,599,82,0],[137,676,86,0],[123,767,111,1],[126,866,108,1],[139,962,112,1],[193,1019,66,0]
  ]},
  'note-015':{zh:'你只管慢慢长，这场雨有我挡。',art:[457,702,1182],stamp:[206,1022],glyphs:[
    [117,193,82,0],[197,179,81,0],[275,161,90,0],[229,337,144,1],[366,318,126,1],[488,283,145,1],[555,292,67,0],
    [132,542,83,0],[208,537,87,0],[301,510,108,0],[297,688,109,1],[409,659,132,1],[537,603,132,1],[618,594,77,0]
  ]},
  'note-019':{zh:'隔着这么远，还想问你累不累。',art:[490,755,1100],stamp:[848,728],glyphs:[
    [115,251,75,0],[191,224,77,0],[264,200,80,0],[343,178,88,0],[442,155,115,1],[510,169,59,0],
    [140,515,80,0],[221,473,92,0],[307,441,90,0],[407,428,93,0],[531,509,114,1],[627,544,83,0],[730,579,122,1],[798,622,66,0]
  ]},
  'world-005':{zh:'诗啊，那就是你。',art:[492,770,1082],stamp:[780,673],glyphs:[
    [178,209,158,1],[302,245,105,0],[379,257,81,0],[243,502,90,0],[339,489,91,0],[424,457,90,0],[559,441,161,1],[649,474,84,0]
  ]},
  'cloud':{zh:'行到水穷处，坐看云起时。',art:[485,793,1104],stamp:[128,874],glyphs:[
    [432,141,91,0],[427,223,86,0],[415,333,124,1],[435,437,94,0],[433,529,86,0],[474,559,57,0],
    [228,268,94,0],[219,357,91,0],[209,477,149,1],[233,602,106,0],[227,696,94,0],[267,740,69,0]
  ]},
};
const pause=/[，。？！、；：,.“”「」]/u;
function setLine(text,[x,y,x2,y2,bend,em,face,vertical],index){
  const chars=Array.from(text);
  const variation=[1.04,.94,1.06,.99,.95,1.11,.96,1.03,.97];
  const sizes=chars.map((c,i)=>pause.test(c) ? 0.61 : variation[(i+index*3)%variation.length]);
  const span=sizes.reduce((s,v)=>s+v,0)-(sizes[0]+sizes.at(-1))/2;
  const length=Math.hypot(x2-x,y2-y);
  const scale=Math.min(em,length/(span*.93));
  const d=Math.min(1,span*scale*1.04/length);
  let offset=0;
  return chars.map((char,i)=>{
    if(i)offset+=(sizes[i]+sizes[i-1])/2;
    const u=span?offset/span:0, t=u*d;
    const loose=4*bend*u*(1-u)+[0,3,-5,1,4,-3,-1,3][(i+index)%8];
    const a=x+(x2-x)*t+(vertical?loose+(pause.test(char)?scale*.37:0):0);
    const b=y+(y2-y)*t+(vertical?0:loose);
    return [Math.round(a),Math.round(b),Math.round(scale*sizes[i]),face];
  });
}
function ink(card){
  const text=card.zh.replaceAll('\n','');
  const custom=hand[card.id];
  const scene=scenes[card.art];
  let out;
  if(custom&&custom.zh===text){
    const {glyphs,stamp,art}=custom;
    out={glyphs,stamp,art};
  }else{
    const parts=card.zh.split('\n');
    if(parts.length!==2||parts.some(s=>!s.length||s.length>11))return;
    const {art,lines,stamp}=scene;
    // Read upright columns from right to left.
    const order=card.art===0?[lines[1],lines[0]]:lines;
    const glyphs=parts.flatMap((s,i)=>setLine(s,order[i],i));
    out={art,glyphs,stamp};
  }
  // Reserve a clean strip below the wash for the source on quoted pages.
  if(card.by!=='日帧'){
    const [x,y,width]=out.art;
    out.art=[x,y,Math.min(width,Math.floor((1440-y)*1.5))];
    out.credit=[84,1484];
  }
  assert.equal(out.glyphs.length,Array.from(text).length,card.id);
  return out;
}
module.exports=ink;
