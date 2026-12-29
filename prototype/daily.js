// One record drives the poem, picture, attribution and margin note together.
globalThis.Daybook=(()=>{
  const cards=[
    {lines:['行到水穷处，','坐看云起时。'],by:'王维',source:'《终南别业》',tag:'看云',aside:'水走到尽头，换了一条路上天。',alt:'红围巾的小毛坐在溪边，山后的云游成了一头鲸。'},
    {lines:['希望长着羽毛，','栖在灵魂里。'],by:'狄金森',source:'《希望》节选 · 日帧译',tag:'敞开',aside:'笼门开着，它却把家安在我头顶。',alt:'小毛打开鸟笼，一只金色的小鸟选择留在它头顶。'},
    {lines:['但愿人长久，','千里共婵娟。'],by:'苏轼',source:'《水调歌头》',tag:'想念',aside:'你那边的月亮，也刚刚亮起来吧。',alt:'小毛和一只小狗各坐在一边的屋顶，望着同一轮满月。'},
    {lines:['小船划得慢，','岸也在身后了。'],by:'日帧',source:'小毛手记 · 原创',tag:'慢行',aside:'回头才发现，树已经变得那么小。',alt:'小毛在纸船上划桨，回头看看远处小岛上的树。'}
  ];
  function at(iso){
    const n=Math.round((Date.parse(iso+'T00:00:00Z')-Date.UTC(2026,11,29))/86400000);
    return (n%cards.length+cards.length)%cards.length;
  }
  const art=i=>'<span class="story-art" role="img" aria-label="'+cards[i].alt+'" style="background-position:'+(i%2*100)+'% '+(i>1?100:0)+'%"></span>';
  return {cards,at,art};
})();
