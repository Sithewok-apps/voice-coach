# Sources for quoted texts

Every `read` piece in `collections.json` that quotes an existing work is listed here. Each text was fetched from the URL shown and copied by script, cut only at sentence or stanza boundaries. Spelling and wording are the source's own; the only changes are typographic (line breaks within a prose paragraph joined; the 19 poems keep the source's verse lines as `\n`, with `\n\n` between stanzas, and in the Tagore and Gibran pieces each source paragraph is one line; italics markers and editorial line numbers removed, `--` set as an em dash, curly quotes made straight, and the all-capital opening words of the Aesop and Kipling pieces set in ordinary case).

Selection rule: first published before 1929, author (and translator, where there is one) died before 1955, works originally in English or in a qualifying old translation, no song lyrics.

Notes:

- Project Gutenberg texts were read from the official mirror `gutenberg.pglaf.org` because `www.gutenberg.org` was down for maintenance on the day of checking (2026-12-03). The same ebook is at `https://www.gutenberg.org/ebooks/<number>`.
- "Author died" gives the translator's or collector's year where that is the person whose rights matter.
- The speeches-and-verse `year` field in the JSON is the year the speech was given or the work first appeared; the "first published" column here gives fuller detail where the two differ.
- The Wikisource pages for the Tilbury speech and the Vivekananda address carry a notice that their source scan is not identified, so those two rest on Wikisource alone and were not compared with a printed edition.
- "She Sells Sea Shells" uses only the traditional four-word line, verified in a 1906 article and repeated three times as an exercise. The longer rhyme ("The shells she sells are sea-shells, I'm sure") is usually traced to a 1908 music-hall song and was left out under the no-lyrics rule. "How much wood would a woodchuck chuck" was left out for the same reason (it is usually traced to a 1902 song).
- The 18 tongue twisters with `source: null`, and all `respond` prompts, are original writing for this app and need no source.

## Great Speeches

| id | title in app | author | work | first published | author died | verified against |
|---|---|---|---|---|---|---|
| speeches-001 | Four Score and Seven Years Ago | Abraham Lincoln | Gettysburg Address | 1863 | 1865 | https://en.wikisource.org/wiki/Gettysburg_Address_(Bliss_copy) |
| speeches-002 | Safe for Democracy | Woodrow Wilson | War Message to Congress | 1917 | 1924 | https://gutenberg.pglaf.org/1/7/4/2/17427/17427.txt (Project Gutenberg ebook #17427) |
| speeches-003 | Sisters and Brothers of America | Swami Vivekananda | Address at the World's Parliament of Religions | 1893 | 1902 | https://en.wikisource.org/wiki/The_Complete_Works_of_Swami_Vivekananda/Volume_1/Addresses_at_The_Parliament_of_Religions/Response_to_Welcome |
| speeches-004 | Farewell at Springfield | Abraham Lincoln | Farewell Address at Springfield | 1861 | 1865 | https://gutenberg.pglaf.org/1/4/7/2/14721/14721-0.txt (Project Gutenberg ebook #14721) |
| speeches-005 | With Malice Toward None | Abraham Lincoln | Second Inaugural Address | 1865 | 1865 | https://gutenberg.pglaf.org/9/2/925/925-0.txt (Project Gutenberg ebook #925) |
| speeches-006 | The Better Angels | Abraham Lincoln | First Inaugural Address | 1861 | 1865 | https://gutenberg.pglaf.org/9/2/925/925-0.txt (Project Gutenberg ebook #925) |
| speeches-007 | We, the Whole People | Susan B. Anthony | Is It a Crime for a Citizen of the United States to Vote? | 1874 (delivered 1873) | 1906 | https://gutenberg.pglaf.org/1/8/2/8/18281/18281.txt (Project Gutenberg ebook #18281) |
| speeches-008 | Liberty or Death | Patrick Henry, as reconstructed by William Wirt | Speech to the Second Virginia Convention | 1817, in Wirt's life of Henry (delivered 1775) | Henry 1799; Wirt 1834 | https://gutenberg.pglaf.org/0/6/6-0.txt (Project Gutenberg ebook #6) |
| speeches-009 | A Difference of Opinion | Thomas Jefferson | First Inaugural Address | 1801 | 1826 | https://gutenberg.pglaf.org/9/2/925/925-0.txt (Project Gutenberg ebook #925) |
| speeches-010 | Cast Down Your Bucket | Booker T. Washington | Atlanta Exposition Address | 1895; text as reprinted in Up From Slavery, 1901 | 1915 | https://gutenberg.pglaf.org/2/3/7/2376/2376-0.txt (Project Gutenberg ebook #2376) |
| speeches-011 | Be of Good Cheer | Plato; translated by Benjamin Jowett | Apology, translated by Benjamin Jowett | 1871 (this translation) | Jowett 1893 | https://gutenberg.pglaf.org/1/6/5/1656/1656-0.txt (Project Gutenberg ebook #1656) |
| speeches-012 | Seventy Years | Mark Twain | Seventieth Birthday Speech | 1905; collected in Mark Twain's Speeches, 1910 | 1910 | https://gutenberg.pglaf.org/3/1/8/3188/3188-0.txt (Project Gutenberg ebook #3188) |
| speeches-013 | We Will Walk on Our Own Feet | Ralph Waldo Emerson | The American Scholar | 1837 | 1882 | https://gutenberg.pglaf.org/1/6/6/4/16643/16643-0.txt (Project Gutenberg ebook #16643) |
| speeches-014 | No Such Word as Fail | Frances Ellen Watkins Harper | Address at the Centennial of the Pennsylvania Society for Promoting the Abolition of Slavery | 1875; text as printed in Masterpieces of Negro Eloquence, 1914 | 1911 | https://gutenberg.pglaf.org/2/2/2/4/22240/22240.txt (Project Gutenberg ebook #22240) |
| speeches-015 | Forty Years More | Sojourner Truth | Address to the American Equal Rights Association | 1867; text as printed in History of Woman Suffrage, vol. 2, 1882 | 1883 | https://gutenberg.pglaf.org/2/8/0/3/28039/28039.txt (Project Gutenberg ebook #28039) |
| speeches-016 | A Disappointed Woman | Lucy Stone | Speech at the National Woman's Rights Convention, Cincinnati | 1855; text as printed in History of Woman Suffrage, vol. 1, 1881 | 1893 | https://gutenberg.pglaf.org/2/8/0/2/28020/28020.txt (Project Gutenberg ebook #28020) |
| speeches-017 | Not Light, but Fire | Frederick Douglass | What to the Slave Is the Fourth of July? | 1852 (pamphlet); text as reprinted in My Bondage and My Freedom, 1855 | 1895 | https://gutenberg.pglaf.org/2/0/202/202-0.txt (Project Gutenberg ebook #202) |
| speeches-018 | The Heart of a King | Elizabeth I | Speech to the Troops at Tilbury | 1654 (delivered 1588) | 1603 | https://en.wikisource.org/wiki/Speech_to_the_Troops_at_Tilbury |
| speeches-019 | Good Faith and Justice | George Washington | Farewell Address | 1796 | 1799 | https://en.wikisource.org/wiki/Washington's_Farewell_Address |
| speeches-020 | The Man in the Arena | Theodore Roosevelt | Citizenship in a Republic | 1910 | 1919 | https://gutenberg.pglaf.org/1/3/9/3/13930/13930-0.txt (Project Gutenberg ebook #13930) |
| speeches-021 | Liberty and Union | Daniel Webster | Second Reply to Hayne | 1830 | 1852 | https://gutenberg.pglaf.org/1/2/6/0/12606/12606-0.txt (Project Gutenberg ebook #12606) |
| speeches-022 | Your Representative Owes You | Edmund Burke | Speech to the Electors of Bristol | 1774 | 1797 | https://gutenberg.pglaf.org/1/5/1/9/15198/15198.txt (Project Gutenberg ebook #15198) |
| speeches-023 | The Whole Earth for Their Tomb | Thucydides; translated by Richard Crawley | The Funeral Oration of Pericles, from the History of the Peloponnesian War, translated by Richard Crawley | 1874 (this translation) | Crawley 1893 | https://gutenberg.pglaf.org/7/1/4/7142/7142-0.txt (Project Gutenberg ebook #7142) |
| speeches-024 | The Solitude of Self | Elizabeth Cady Stanton | The Solitude of Self | 1892; text as printed in The History of Woman Suffrage, vol. 4, 1902 | 1902 | https://gutenberg.pglaf.org/2/9/8/7/29870/29870.txt (Project Gutenberg ebook #29870) |
| speeches-025 | The Age Before Us | Rabindranath Tagore | Nationalism | 1917 | 1941 | https://gutenberg.pglaf.org/4/0/7/6/40766/40766-0.txt (Project Gutenberg ebook #40766) |

## Poems and Stories

| id | title in app | author | work | first published | author died | verified against |
|---|---|---|---|---|---|---|
| verse-001 | Hope Is the Thing with Feathers | Emily Dickinson | Poems, Second Series | 1891 (posthumous) | 1886 | https://gutenberg.pglaf.org/1/2/2/4/12242/12242-0.txt (Project Gutenberg ebook #12242) |
| verse-002 | Daffodils | William Wordsworth | I Wandered Lonely as a Cloud | 1807; text as printed in The Oxford Book of English Verse, 1900 | 1850 | https://gutenberg.pglaf.org/6/6/6/1/66619/66619-0.txt (Project Gutenberg ebook #66619) |
| verse-003 | My Shadow | Robert Louis Stevenson | A Child's Garden of Verses | 1885 | 1894 | https://gutenberg.pglaf.org/2/5/6/0/25609/25609.txt (Project Gutenberg ebook #25609) |
| verse-004 | The Owl and the Pussy-Cat | Edward Lear | Nonsense Songs, Stories, Botany, and Alphabets | 1870 (magazine); Nonsense Songs, 1871 | 1888 | https://gutenberg.pglaf.org/1/3/6/5/13650/13650-0.txt (Project Gutenberg ebook #13650) |
| verse-005 | Afternoon on a Hill | Edna St. Vincent Millay | Renascence and Other Poems | 1917 | 1950 | https://gutenberg.pglaf.org/1/0/109/109-0.txt (Project Gutenberg ebook #109) |
| verse-006 | A Visit from St. Nicholas | Clement Clarke Moore | A Visit from St. Nicholas | 1823 | 1863 | https://gutenberg.pglaf.org/1/7/1/3/17135/17135-0.txt (Project Gutenberg ebook #17135) |
| verse-007 | One Dollar and Eighty-Seven Cents | O. Henry | The Gift of the Magi | 1905; collected in The Four Million, 1906 | 1910 | https://gutenberg.pglaf.org/2/7/7/2776/2776-0.txt (Project Gutenberg ebook #2776) |
| verse-008 | Down the Rabbit-Hole | Lewis Carroll | Alice's Adventures in Wonderland | 1865 | 1898 | https://gutenberg.pglaf.org/1/11/11-0.txt (Project Gutenberg ebook #11) |
| verse-009 | Four Little Rabbits | Beatrix Potter | The Tale of Peter Rabbit | 1902 | 1943 | https://gutenberg.pglaf.org/1/4/8/3/14838/14838-0.txt (Project Gutenberg ebook #14838) |
| verse-010 | The Crow and the Pitcher | Aesop; translated by George Fyler Townsend | Aesop's Fables, translated by George Fyler Townsend | 1867 (this translation) | Townsend 1900 | https://gutenberg.pglaf.org/2/21/21-0.txt (Project Gutenberg ebook #21) |
| verse-011 | The North Wind and the Sun | Aesop; translated by George Fyler Townsend | Aesop's Fables, translated by George Fyler Townsend | 1867 (this translation) | Townsend 1900 | https://gutenberg.pglaf.org/2/21/21-0.txt (Project Gutenberg ebook #21) |
| verse-012 | What Is Real? | Margery Williams | The Velveteen Rabbit | 1922 | 1944 | https://gutenberg.pglaf.org/1/1/7/5/11757/11757.txt (Project Gutenberg ebook #11757) |
| verse-013 | When I Heard the Learn'd Astronomer | Walt Whitman | Leaves of Grass | 1865 (Drum-Taps); later in Leaves of Grass | 1892 | https://gutenberg.pglaf.org/1/3/2/1322/1322-0.txt (Project Gutenberg ebook #1322) |
| verse-014 | Sonnet 18 | William Shakespeare | Sonnets | 1609 | 1616 | https://gutenberg.pglaf.org/1/0/4/1041/1041-0.txt (Project Gutenberg ebook #1041) |
| verse-015 | The Tiger | William Blake | Songs of Experience | 1794; text as printed in The Oxford Book of English Verse, 1900 | 1827 | https://gutenberg.pglaf.org/6/6/6/1/66619/66619-0.txt (Project Gutenberg ebook #66619) |
| verse-016 | Remember | Christina Rossetti | Goblin Market and Other Poems | 1862; text as printed in The Oxford Book of English Verse, 1900 | 1894 | https://gutenberg.pglaf.org/6/6/6/1/66619/66619-0.txt (Project Gutenberg ebook #66619) |
| verse-017 | We Wear the Mask | Paul Laurence Dunbar | Lyrics of Lowly Life | 1895 (Majors and Minors); Lyrics of Lowly Life, 1896 | 1906 | https://gutenberg.pglaf.org/1/8/3/3/18338/18338.txt (Project Gutenberg ebook #18338) |
| verse-018 | Where the Mind Is Without Fear | Rabindranath Tagore | Gitanjali | 1912 | 1941 | https://gutenberg.pglaf.org/7/1/6/7164/7164-0.txt (Project Gutenberg ebook #7164) |
| verse-019 | Palanquin-Bearers | Sarojini Naidu | The Golden Threshold | 1905 | 1949 | https://gutenberg.pglaf.org/6/8/680/680.txt (Project Gutenberg ebook #680) |
| verse-020 | On Children | Kahlil Gibran | The Prophet | 1923 | 1931 | https://gutenberg.pglaf.org/5/8/5/8/58585/58585-0.txt (Project Gutenberg ebook #58585) |
| verse-021 | The Tropics in New York | Claude McKay | Harlem Shadows | 1920; collected in Harlem Shadows, 1922 | 1948 | https://en.wikisource.org/wiki/Harlem_Shadows/The_Tropics_in_New_York |
| verse-022 | There Will Come Soft Rains | Sara Teasdale | Flame and Shadow | 1918; collected in Flame and Shadow, 1920 | 1933 | https://gutenberg.pglaf.org/5/9/591/591.txt (Project Gutenberg ebook #591) |
| verse-023 | A Truth Universally Acknowledged | Jane Austen | Pride and Prejudice | 1813 | 1817 | https://gutenberg.pglaf.org/1/3/4/1342/1342-0.txt (Project Gutenberg ebook #1342) |
| verse-024 | No Possibility of a Walk | Charlotte Brontë | Jane Eyre | 1847 | 1855 | https://gutenberg.pglaf.org/1/2/6/1260/1260-0.txt (Project Gutenberg ebook #1260) |
| verse-025 | You Don't Know About Me | Mark Twain | Adventures of Huckleberry Finn | 1884 | 1910 | https://gutenberg.pglaf.org/7/76/76-0.txt (Project Gutenberg ebook #76) |
| verse-026 | Spring-Cleaning | Kenneth Grahame | The Wind in the Willows | 1908 | 1932 | https://gutenberg.pglaf.org/2/8/289/289-0.txt (Project Gutenberg ebook #289) |
| verse-027 | All Children, Except One | J. M. Barrie | Peter and Wendy | 1911 | 1937 | https://gutenberg.pglaf.org/1/16/16-0.txt (Project Gutenberg ebook #16) |
| verse-028 | A Wild Little Girl of Seven | Zitkala-Ša | Impressions of an Indian Childhood | 1900 (Atlantic Monthly); collected in American Indian Stories, 1921 | 1938 | https://gutenberg.pglaf.org/1/0/3/7/10376/10376-0.txt (Project Gutenberg ebook #10376) |
| verse-029 | Some Advice | F. Scott Fitzgerald | The Great Gatsby | 1925 | 1940 | https://gutenberg.pglaf.org/6/4/3/1/64317/64317-0.txt (Project Gutenberg ebook #64317) |
| verse-030 | The Cat That Walked by Himself | Rudyard Kipling | Just So Stories | 1902 | 1936 | https://gutenberg.pglaf.org/2/7/8/2781/2781-0.txt (Project Gutenberg ebook #2781) |
| verse-031 | Ozymandias | Percy Bysshe Shelley | Ozymandias | 1818 | 1822 | https://gutenberg.pglaf.org/4/8/0/4800/4800-0.txt (Project Gutenberg ebook #4800) |
| verse-032 | Jabberwocky | Lewis Carroll | Through the Looking-Glass | 1871 | 1898 | https://gutenberg.pglaf.org/1/12/12-0.txt (Project Gutenberg ebook #12) |
| verse-033 | The New Colossus | Emma Lazarus | The New Colossus | 1883 | 1887 | https://gutenberg.pglaf.org/3/2/9/3295/3295-0.txt (Project Gutenberg ebook #3295) |
| verse-034 | The Best of Times | Charles Dickens | A Tale of Two Cities | 1859 | 1870 | https://gutenberg.pglaf.org/9/98/98-0.txt (Project Gutenberg ebook #98) |
| verse-035 | What a Lark! | Virginia Woolf | Mrs. Dalloway | 1925 | 1941 | https://gutenberg.pglaf.org/7/1/8/6/71865/71865-0.txt (Project Gutenberg ebook #71865) |

## Tongue Twisters (traditional and quoted)

| id | title in app | author | work | first published | author died | verified against |
|---|---|---|---|---|---|---|
| twisters-001 | Peter Piper | Traditional; collected by James Orchard Halliwell | Peter Piper (traditional tongue twister) | The Nursery Rhymes of England (first edition 1842; text from the 1886 edition) | Halliwell 1889 | https://gutenberg.pglaf.org/3/2/4/1/32415/32415.txt (Project Gutenberg ebook #32415) |
| twisters-002 | Billy Button | Anonymous | Peter Piper's Practical Principles of Plain and Perfect Pronunciation | 1813 | n/a (anonymous, 1813) | https://gutenberg.pglaf.org/2/5/0/2/25027/25027.txt (Project Gutenberg ebook #25027) |
| twisters-003 | Walter Waddle | Anonymous | Peter Piper's Practical Principles of Plain and Perfect Pronunciation | 1813 | n/a (anonymous, 1813) | https://gutenberg.pglaf.org/2/5/0/2/25027/25027.txt (Project Gutenberg ebook #25027) |
| twisters-010 | She Sells Sea Shells | Traditional; quoted by Joseph Jastrow | She Sells Sea Shells (traditional tongue twister) | "The Lapses of Speech," Popular Science Monthly, February 1906 | Jastrow 1944 | https://en.wikisource.org/wiki/Popular_Science_Monthly/Volume_68/February_1906/The_Lapses_of_Speech |
| twisters-011 | Betty Botta | Carolyn Wells | The Jingle Book | 1899 | 1942 | https://gutenberg.pglaf.org/2/4/5/6/24560/24560.txt (Project Gutenberg ebook #24560) |
| twisters-012 | The Tutor | Carolyn Wells | The Jingle Book | 1899 | 1942 | https://gutenberg.pglaf.org/2/4/5/6/24560/24560.txt (Project Gutenberg ebook #24560) |
| twisters-013 | Robert Rowley | Traditional; collected by James Orchard Halliwell | Robert Rowley (traditional tongue twister) | The Nursery Rhymes of England (first edition 1842; text from the 1886 edition) | Halliwell 1889 | https://gutenberg.pglaf.org/3/2/4/1/32415/32415.txt (Project Gutenberg ebook #32415) |
| twisters-014 | Neddy Noodle | Anonymous | Peter Piper's Practical Principles of Plain and Perfect Pronunciation | 1813 | n/a (anonymous, 1813) | https://gutenberg.pglaf.org/2/5/0/2/25027/25027.txt (Project Gutenberg ebook #25027) |
| twisters-023 | The Thatcher of Thatchwood | Traditional; collected by James Orchard Halliwell | The Thatcher of Thatchwood (traditional tongue twister) | The Nursery Rhymes of England (first edition 1842; text from the 1886 edition) | Halliwell 1889 | https://gutenberg.pglaf.org/3/2/4/1/32415/32415.txt (Project Gutenberg ebook #32415) |
| twisters-024 | The Twister | Traditional (John Wallis, Grammatica Linguae Anglicanae); collected by James Orchard Halliwell | The Twister (traditional tongue twister) | 1653; The Nursery Rhymes of England (first edition 1842; text from the 1886 edition) | Wallis 1703; Halliwell 1889 | https://gutenberg.pglaf.org/3/2/4/1/32415/32415.txt (Project Gutenberg ebook #32415) |
| twisters-025 | The Cambric Handkerchief | Traditional; collected by James Orchard Halliwell | The Cambric Handkerchief (traditional tongue twister) | The Nursery Rhymes of England (first edition 1842; text from the 1886 edition) | Halliwell 1889 | https://gutenberg.pglaf.org/3/2/4/1/32415/32415.txt (Project Gutenberg ebook #32415) |
| twisters-026 | Theophilus Thistle | Traditional; as printed in Clarence Stratton, Public Speaking | Theophilus Thistle (traditional tongue twister) | traditional; this printing 1920 | n/a (traditional, anonymous) | https://gutenberg.pglaf.org/1/7/3/1/17318/17318.txt (Project Gutenberg ebook #17318) |
